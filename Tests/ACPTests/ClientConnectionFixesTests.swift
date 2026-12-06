import XCTest
@testable import ACP
@testable import ACPModel
import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

private actor TestSink<T: Sendable> {
    private var items: [T] = []

    func append(_ item: T) {
        items.append(item)
    }

    func snapshot() -> [T] {
        items
    }
}

/// Mock agent peer over pipes that speaks ACP ND-JSON for ClientConnection tests.
private final class PipeMockAgent: @unchecked Sendable {
    private let input: FileHandle
    private let output: FileHandle
    private let readQueue = DispatchQueue(label: "test.mock.agent.read")
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    var promptDelaySeconds: TimeInterval = 0
    var onNotification: (@Sendable (JsonRpcNotification) -> Void)?

    init(input: FileHandle, output: FileHandle) {
        self.input = input
        self.output = output
    }

    func start() {
        readQueue.async { [weak self] in
            self?.loop()
        }
    }

    private func loop() {
        var buffer = Data()
        var readBuffer = [UInt8](repeating: 0, count: 4096)
        let fd = input.fileDescriptor
        let newline = UInt8(ascii: "\n")

        while true {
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
                if errno == EINTR { continue }
                break
            }
            if bytesRead == 0 {
                break
            }
            buffer.append(contentsOf: readBuffer[0..<bytesRead])
            var start = buffer.startIndex
            while let idx = buffer[start...].firstIndex(of: newline) {
                let slice = buffer[start..<idx]
                start = buffer.index(after: idx)
                if let msg = try? decoder.decode(JsonRpcMessage.self, from: Data(slice)) {
                    handle(msg)
                }
            }
            if start > buffer.startIndex {
                buffer.removeSubrange(buffer.startIndex..<start)
            }
        }
    }

    private func handle(_ message: JsonRpcMessage) {
        switch message {
        case .request(let req):
            switch req.method {
            case "initialize":
                let resp = InitializeResponse(
                    protocolVersion: .current,
                    agentCapabilities: AgentCapabilities(loadSession: true),
                    agentInfo: Implementation(name: "MockPipeAgent", version: "1.0.0")
                )
                sendResponse(id: req.id, result: resp)

            case "session/new":
                let resp = NewSessionResponse(sessionId: SessionId("sess-pipe-1"))
                sendResponse(id: req.id, result: resp)

            case "session/prompt":
                let delay = promptDelaySeconds
                DispatchQueue.global().asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self else { return }
                    let update = SessionUpdate.agentMessageChunk(
                        AgentMessageChunk(content: .text(TextContent(text: "hello from pipe")))
                    )
                    let payload: [String: JsonValue] = [
                        "sessionId": .string("sess-pipe-1"),
                        "update": (try? self.toJsonValue(update)) ?? .null
                    ]
                    self.sendNotification(method: "session/update", params: .object(payload))
                    self.sendResponse(id: req.id, result: PromptResponse(stopReason: .endTurn))
                }

            default:
                sendResponse(id: req.id, result: JsonValue.object([:]))
            }

        case .notification(let notif):
            onNotification?(notif)

        case .response, .error:
            break
        }
    }

    private func toJsonValue<T: Encodable>(_ value: T) throws -> JsonValue {
        let data = try encoder.encode(value)
        return try decoder.decode(JsonValue.self, from: data)
    }

    private func sendResponse<T: Encodable>(id: RequestId, result: T) {
        guard let jsonValue = try? toJsonValue(result) else { return }
        let msg = JsonRpcMessage.response(JsonRpcResponse(id: id, result: jsonValue))
        send(msg)
    }

    private func sendNotification(method: String, params: JsonValue) {
        let msg = JsonRpcMessage.notification(JsonRpcNotification(method: method, params: params))
        send(msg)
    }

    private func send(_ msg: JsonRpcMessage) {
        guard var data = try? encoder.encode(msg) else { return }
        data.append(UInt8(ascii: "\n"))
        try? output.write(contentsOf: data)
    }
}

final class ClientConnectionFixesTests: XCTestCase {

    // swiftlint:disable:next function_body_length
    func testClientConnectionConnectPromptSessionScopedUpdatesAndCancelOverPipes() async throws {
        final class RecordingClient: Client, @unchecked Sendable {
            let scopedUpdates = TestSink<(String, SessionUpdate)>()
            let legacyUpdates = TestSink<SessionUpdate>()

            var capabilities: ClientCapabilities { ClientCapabilities() }

            func onSessionUpdate(_ update: SessionUpdate) async {
                await legacyUpdates.append(update)
            }

            func onSessionUpdate(sessionId: SessionId, _ update: SessionUpdate) async {
                await scopedUpdates.append((sessionId.value, update))
            }
        }

        let clientToAgent = Pipe()
        let agentToClient = Pipe()

        let mockAgent = PipeMockAgent(
            input: clientToAgent.fileHandleForReading,
            output: agentToClient.fileHandleForWriting
        )
        let receivedNotifications = TestSink<String>()
        mockAgent.onNotification = { notif in
            Task { await receivedNotifications.append(notif.method) }
        }
        // Delay response past defaultTimeoutSeconds (0.2s) and pass timeoutSeconds: .infinity to verify override works.
        mockAgent.promptDelaySeconds = 0.4
        mockAgent.start()

        let wireLog = TestSink<(WireDirection, String)>()
        let transport = StdioTransport(
            input: agentToClient.fileHandleForReading,
            output: clientToAgent.fileHandleForWriting
        ) { direction, line in
            Task { await wireLog.append((direction, line)) }
        }

        let client = RecordingClient()
        let connection = ClientConnection(
            transport: transport,
            client: client,
            defaultTimeoutSeconds: 0.2
        )

        let info = try await connection.connect()
        XCTAssertEqual(info?.name, "MockPipeAgent")

        let session = try await connection.createSession(
            request: NewSessionRequest(cwd: "/tmp", mcpServers: [])
        )
        XCTAssertEqual(session.sessionId.value, "sess-pipe-1")

        let promptResp = try await connection.prompt(
            request: PromptRequest(
                sessionId: session.sessionId,
                prompt: [.text(TextContent(text: "hi"))]
            ),
            timeoutSeconds: .infinity
        )
        XCTAssertEqual(promptResp.stopReason, .endTurn)

        try await connection.cancel(sessionId: session.sessionId)
        try await Task.sleep(nanoseconds: 150_000_000)

        let updates = await client.scopedUpdates.snapshot()
        XCTAssertEqual(updates.count, 1)
        XCTAssertEqual(updates.first?.0, "sess-pipe-1")

        let notifs = await receivedNotifications.snapshot()
        XCTAssertTrue(notifs.contains("session/cancel"))

        let wire = await wireLog.snapshot()
        XCTAssertTrue(wire.contains { $0.0 == .outgoing && $0.1.contains("\"initialize\"") })
        XCTAssertTrue(wire.contains { $0.0 == .incoming && $0.1.contains("MockPipeAgent") })

        await connection.disconnect()
        try? clientToAgent.fileHandleForWriting.close()
        try? agentToClient.fileHandleForWriting.close()
    }

    func testLegacyClientStillReceivesUpdatesViaDefaultForwarding() async throws {
        final class LegacyClient: Client, @unchecked Sendable {
            let updates = TestSink<SessionUpdate>()
            var capabilities: ClientCapabilities { ClientCapabilities() }

            func onSessionUpdate(_ update: SessionUpdate) async {
                await updates.append(update)
            }
        }

        let clientToAgent = Pipe()
        let agentToClient = Pipe()

        let mockAgent = PipeMockAgent(
            input: clientToAgent.fileHandleForReading,
            output: agentToClient.fileHandleForWriting
        )
        mockAgent.start()

        let transport = StdioTransport(
            input: agentToClient.fileHandleForReading,
            output: clientToAgent.fileHandleForWriting
        )
        let client = LegacyClient()
        let connection = ClientConnection(transport: transport, client: client)

        _ = try await connection.connect()
        let session = try await connection.createSession(
            request: NewSessionRequest(cwd: "/tmp", mcpServers: [])
        )
        _ = try await connection.prompt(
            request: PromptRequest(
                sessionId: session.sessionId,
                prompt: [.text(TextContent(text: "hi"))]
            )
        )
        try await Task.sleep(nanoseconds: 100_000_000)

        let updates = await client.updates.snapshot()
        XCTAssertEqual(updates.count, 1)

        await connection.disconnect()
        try? clientToAgent.fileHandleForWriting.close()
        try? agentToClient.fileHandleForWriting.close()
    }

    func testStdioTransportBufferedCRLFAndLargePayload() async throws {
        let readPipe = Pipe()
        let writePipe = Pipe()
        let transport = StdioTransport(
            input: readPipe.fileHandleForReading,
            output: writePipe.fileHandleForWriting
        )

        let received = TestSink<JsonRpcMessage>()
        let collectTask = Task {
            for await msg in transport.messages {
                await received.append(msg)
                if await received.snapshot().count >= 2 { break }
            }
        }

        try await transport.start()

        let largeText = String(repeating: "a", count: 120_000)
        let line1 = #"{"jsonrpc":"2.0","id":1,"method":"ping"}"# + "\r\n"
        let line2 = #"{"jsonrpc":"2.0","id":2,"method":"big","params":{"text":"\#(largeText)"}}"# + "\n"
        let combined = Data((line1 + line2).utf8)
        readPipe.fileHandleForWriting.write(combined)

        try await Task.sleep(nanoseconds: 300_000_000)
        collectTask.cancel()

        let msgs = await received.snapshot()
        XCTAssertEqual(msgs.count, 2)
        if case .request(let req2) = msgs.last {
            XCTAssertEqual(req2.method, "big")
        } else {
            XCTFail("Expected second message to be a request")
        }

        await transport.close()
        try? readPipe.fileHandleForWriting.close()
        try? writePipe.fileHandleForWriting.close()
    }
}
