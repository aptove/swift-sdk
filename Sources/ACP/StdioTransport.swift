import ACPModel
import Dispatch
import Foundation
import Logging
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Direction of a raw ND-JSON wire message observed on ``StdioTransport``.
public enum WireDirection: String, Sendable {
    case incoming
    case outgoing
}

/// STDIO transport implementation for ACP.
///
/// This transport communicates over standard input/output streams,
/// which is commonly used for command-line agents.
///
/// ## Message Framing
///
/// Messages are framed using newline-delimited JSON (ND-JSON):
/// - Each JSON-RPC message is serialized to a single line
/// - Lines are terminated with `\n`
/// - Malformed JSON is logged and skipped
///
/// ## Usage Example
///
/// ```swift
/// let transport = StdioTransport()
///
/// // Start the transport (returns as soon as background read/write loops are running)
/// try await transport.start()
///
/// // Send a message
/// let request = JsonRpcRequest(id: .int(1), method: "initialize", params: nil)
/// try await transport.send(.request(request))
///
/// // Receive messages
/// for await message in transport.messages {
///     print("Received: \(message)")
/// }
///
/// // Clean shutdown
/// await transport.close()
/// ```
public final class StdioTransport: Transport, @unchecked Sendable {
    private static let readChunkSize = 65_536
    private static let maxLineBytes = 50 * 1024 * 1024 // 50 MB

    private let logger = Logger(label: "StdioTransport")

    private let stateActor: StateActor
    private let input: FileHandle
    private let output: FileHandle
    private let onRawMessage: (@Sendable (WireDirection, String) -> Void)?
    private let readQueue = DispatchQueue(label: "com.acp.stdio.read", qos: .userInitiated)
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    /// Initialize a new STDIO transport.
    ///
    /// - Parameters:
    ///   - input: File handle for reading (defaults to standard input)
    ///   - output: File handle for writing (defaults to standard output)
    ///   - onRawMessage: Optional callback invoked with raw ND-JSON lines as they are read or written
    public init(
        input: FileHandle = .standardInput,
        output: FileHandle = .standardOutput,
        onRawMessage: (@Sendable (WireDirection, String) -> Void)? = nil
    ) {
        self.input = input
        self.output = output
        self.onRawMessage = onRawMessage
        self.stateActor = StateActor()
    }

    public var state: AsyncStream<TransportState> {
        stateActor.stateStream
    }

    public func start() async throws {
        logger.trace("Starting transport")

        try await stateActor.transitionTo(.starting)

        let writeTask = Task<Void, Never> { [weak self] in
            guard let self else { return }
            await self.writeLoop()
        }

        await stateActor.setWriteTask(writeTask)
        readQueue.async { [weak self] in
            self?.blockingReadLoop()
        }

        try await stateActor.transitionTo(.started)
        logger.trace("Transport started")
    }

    public func send(_ message: JsonRpcMessage) async throws {
        logger.trace("Enqueueing message: \(message)")
        try await stateActor.enqueue(message)
    }

    public var messages: AsyncStream<JsonRpcMessage> {
        stateActor.messageStream
    }

    public func close() async {
        logger.trace("Closing transport")
        await stateActor.close()
    }

    // MARK: - Private Methods

    private func blockingReadLoop() {
        logger.trace("Read loop started")

        defer {
            logger.trace("Read loop exiting")
            Task { await self.close() }
        }

        var buffer = Data()
        var readBuffer = [UInt8](repeating: 0, count: Self.readChunkSize)
        let fd = input.fileDescriptor
        let newline = UInt8(ascii: "\n")
        let carriageReturn = UInt8(ascii: "\r")

        while !stateActor.isClosingOrClosed {
            let bytesRead = readBuffer.withUnsafeMutableBytes { rawBuf -> Int in
                guard let baseAddress = rawBuf.baseAddress else { return -1 }
                #if canImport(Darwin)
                return Darwin.read(fd, baseAddress, rawBuf.count)
                #elseif canImport(Glibc)
                return Glibc.read(fd, baseAddress, rawBuf.count)
                #else
                return -1
                #endif
            }

            if bytesRead < 0 {
                let err = errno
                if err == EINTR { continue }
                if !stateActor.isClosingOrClosed {
                    logger.error("Read loop error: errno=\(err)")
                }
                break
            }

            if bytesRead == 0 {
                // Flush any trailing line without newline before EOF
                if !buffer.isEmpty {
                    handleRawLineData(buffer, carriageReturn: carriageReturn)
                    buffer.removeAll(keepingCapacity: false)
                }
                logger.trace("End of stream")
                break
            }

            buffer.append(contentsOf: readBuffer[0..<bytesRead])

            if buffer.count > Self.maxLineBytes, !buffer.contains(newline) {
                logger.warning("Line exceeded maximum size (\(Self.maxLineBytes) bytes); discarding buffer")
                buffer.removeAll(keepingCapacity: false)
                continue
            }

            var lineStart = buffer.startIndex
            while let newlineIndex = buffer[lineStart...].firstIndex(of: newline) {
                let lineData = buffer[lineStart..<newlineIndex]
                handleRawLineData(lineData, carriageReturn: carriageReturn)
                lineStart = buffer.index(after: newlineIndex)
            }

            if lineStart > buffer.startIndex {
                buffer.removeSubrange(buffer.startIndex..<lineStart)
            }
        }
    }

    private func handleRawLineData<D: DataProtocol>(_ rawSlice: D, carriageReturn: UInt8) where D.Index == Data.Index {
        var slice = Data(rawSlice)
        if slice.last == carriageReturn {
            slice.removeLast()
        }
        guard !slice.isEmpty else { return }

        guard let line = String(data: slice, encoding: .utf8) else {
            logger.warning("Failed to decode UTF-8 line from input")
            return
        }

        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        onRawMessage?(.incoming, trimmed)

        guard let message = try? decoder.decode(JsonRpcMessage.self, from: Data(trimmed.utf8)) else {
            logger.warning("Failed to parse message, skipping: \(trimmed)")
            return
        }

        logger.trace("Received message: \(message)")
        stateActor.deliver(message)
    }

    private func writeLoop() async {
        logger.trace("Write loop started")

        defer {
            logger.trace("Write loop exiting")
            Task { await self.close() }
        }

        do {
            for await message in stateActor.sendQueue {
                if Task.isCancelled { break }

                let data = try encoder.encode(message)
                guard let json = String(data: data, encoding: .utf8) else {
                    logger.error("Failed to encode message as UTF-8")
                    continue
                }

                onRawMessage?(.outgoing, json)

                var payload = data
                payload.append(UInt8(ascii: "\n"))
                try writeAll(payload)
                logger.trace("Sent message: \(message)")
            }
        } catch is CancellationError {
            logger.trace("Write loop cancelled")
        } catch {
            if !stateActor.isClosingOrClosed {
                logger.error("Write loop error: \(error)")
            }
        }
    }

    private func writeAll(_ data: Data) throws {
        try output.write(contentsOf: data)
    }
}

// MARK: - State Actor

private final class AtomicFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false

    var isSet: Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set() {
        lock.lock()
        value = true
        lock.unlock()
    }
}

private actor StateActor {
    private var currentState: TransportState = .created
    private let closingFlag = AtomicFlag()

    private let stateContinuation: AsyncStream<TransportState>.Continuation
    private let messageContinuation: AsyncStream<JsonRpcMessage>.Continuation
    private let sendContinuation: AsyncStream<JsonRpcMessage>.Continuation

    private var writeTask: Task<Void, Never>?

    let stateStream: AsyncStream<TransportState>
    let messageStream: AsyncStream<JsonRpcMessage>
    let sendQueue: AsyncStream<JsonRpcMessage>

    init() {
        (stateStream, stateContinuation) = AsyncStream.makeStream()
        (messageStream, messageContinuation) = AsyncStream.makeStream()
        (sendQueue, sendContinuation) = AsyncStream.makeStream()

        stateContinuation.yield(.created)
    }

    nonisolated var isClosingOrClosed: Bool {
        closingFlag.isSet
    }

    nonisolated func deliver(_ message: JsonRpcMessage) {
        messageContinuation.yield(message)
    }

    func setWriteTask(_ writeTask: Task<Void, Never>) {
        self.writeTask = writeTask
    }

    func transitionTo(_ newState: TransportState) throws {
        switch (currentState, newState) {
        case (.created, .starting),
             (.starting, .started),
             (.started, .closing),
             (.starting, .closing),
             (.closing, .closed):
            currentState = newState
            if newState == .closing || newState == .closed {
                closingFlag.set()
            }
            stateContinuation.yield(newState)

            if newState == .closed {
                stateContinuation.finish()
                messageContinuation.finish()
                sendContinuation.finish()
            }
        default:
            throw TransportError.invalidStateTransition(from: currentState, to: newState)
        }
    }

    func enqueue(_ message: JsonRpcMessage) throws {
        guard currentState == .started else {
            throw TransportError.notStarted
        }
        sendContinuation.yield(message)
    }

    func close() {
        guard currentState != .closed && currentState != .closing else {
            return
        }
        if currentState == .created {
            // Allow idempotent close before start()
            closingFlag.set()
            currentState = .closed
            stateContinuation.yield(.closed)
            stateContinuation.finish()
            messageContinuation.finish()
            sendContinuation.finish()
            return
        }

        try? transitionTo(.closing)
        writeTask?.cancel()
        writeTask = nil
        sendContinuation.finish()
        messageContinuation.finish()

        try? transitionTo(.closed)
    }
}

// MARK: - Errors

public enum TransportError: Error {
    case invalidStateTransition(from: TransportState, to: TransportState)
    case notStarted
    case encodingFailed
    case decodingFailed
}
