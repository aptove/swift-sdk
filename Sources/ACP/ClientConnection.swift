import ACPModel
import Foundation

/// Manages a client's connection to an agent over a transport.
///
/// ClientConnection handles the ACP protocol lifecycle on the client side:
/// - Sends initialization requests with client capabilities
/// - Creates and loads sessions on the agent
/// - Sends prompts and receives responses
/// - Receives session updates from the agent
///
/// ## Usage
///
/// ```swift
/// let transport = StdioTransport()
/// let client = MyClient()
/// let connection = ClientConnection(transport: transport, client: client)
///
/// // Connect and initialize
/// let agentInfo = try await connection.connect()
///
/// // Create a session
/// let session = try await connection.createSession(
///     request: NewSessionRequest()
/// )
///
/// // Send a prompt
/// let response = try await connection.prompt(
///     request: PromptRequest(sessionId: session.sessionId)
/// )
///
/// // Disconnect when done
/// try await connection.disconnect()
/// ```
public actor ClientConnection {
    // MARK: - State

    /// Current connection state.
    public enum State: Sendable, Equatable {
        case disconnected
        case connecting
        case connected
        case disconnecting
    }

    /// The underlying protocol layer.
    private let protocolLayer: Protocol

    /// The client delegate.
    private let client: any Client

    /// Current connection state.
    public private(set) var state: State = .disconnected

    /// Agent info received during initialization.
    public private(set) var agentInfo: Implementation?

    /// Agent capabilities received during initialization.
    public private(set) var agentCapabilities: AgentCapabilities?

    /// Protocol version negotiated during initialization.
    public private(set) var protocolVersion: ProtocolVersion?

    /// Task handling incoming notifications.
    private var notificationHandler: Task<Void, Never>?

    // MARK: - Initialization

    /// Create a client connection with a transport and client.
    ///
    /// - Parameters:
    ///   - transport: Transport for communication
    ///   - client: Client delegate to receive callbacks
    ///   - defaultTimeoutSeconds: Default timeout for requests in seconds (default: 30)
    public init(transport: any Transport, client: any Client, defaultTimeoutSeconds: TimeInterval = 30) {
        self.protocolLayer = Protocol(transport: transport, defaultTimeoutSeconds: defaultTimeoutSeconds)
        self.client = client
    }

    // MARK: - Lifecycle

    /// Connect to the agent and perform initialization.
    ///
    /// - Parameter version: Protocol version to request (defaults to current)
    /// - Returns: The agent info from the initialization response
    /// - Throws: Error if connection fails
    @discardableResult
    public func connect(version: ProtocolVersion = .current) async throws -> Implementation? {
        guard state == .disconnected else {
            throw ClientError.alreadyConnected
        }

        state = .connecting

        do {
            // Start the protocol layer
            try await protocolLayer.start()

            // Register notification handler for session updates
            await registerNotificationHandlers()

            // Register request handlers for agent->client requests
            await registerRequestHandlers()

            // Send initialize request
            let initRequest = InitializeRequest(
                protocolVersion: version,
                clientCapabilities: client.capabilities,
                clientInfo: client.info
            )

            let response = try await protocolLayer.initialize(request: initRequest)

            // Store agent info
            self.agentInfo = response.agentInfo
            self.agentCapabilities = response.agentCapabilities
            self.protocolVersion = response.protocolVersion

            state = .connected

            // Notify client
            await client.onConnected()

            return response.agentInfo
        } catch {
            state = .disconnected
            throw error
        }
    }

    /// Disconnect from the agent.
    public func disconnect() async {
        guard state == .connected else {
            return
        }

        state = .disconnecting

        // Stop notification handler
        notificationHandler?.cancel()
        notificationHandler = nil

        // Close protocol layer
        await protocolLayer.close()

        state = .disconnected

        // Notify client
        await client.onDisconnected(error: nil)
    }

    // MARK: - Session Operations

    /// Create a new session on the agent.
    ///
    /// - Parameter request: Session creation parameters
    /// - Returns: Session creation response
    /// - Throws: Error if session creation fails
    public func createSession(request: NewSessionRequest) async throws -> NewSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.createSession(request: request)
    }

    /// Load an existing session on the agent.
    ///
    /// - Parameter request: Session load parameters
    /// - Returns: Session load response
    /// - Throws: Error if session loading fails
    public func loadSession(request: LoadSessionRequest) async throws -> LoadSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.loadSession(request: request)
    }

    // MARK: - Unstable Session Operations

    /// List existing sessions from the agent.
    ///
    /// This method is only available if the agent advertises the `session.list` capability.
    ///
    /// - Note: This is an **UNSTABLE** API that may change without notice.
    ///
    /// - Parameter request: The list sessions request with optional filters
    /// - Returns: List of sessions with optional pagination cursor
    /// - Throws: Error if listing fails or capability not supported
    @available(*, message: "Unstable API - may change without notice")
    public func listSessions(request: ListSessionsRequest) async throws -> ListSessionsResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.request(
            method: "session/list",
            params: request,
            responseType: ListSessionsResponse.self
        )
    }

    /// Fork an existing session to create a new independent session.
    ///
    /// Creates a new session based on the context of an existing one, allowing
    /// operations like generating summaries without affecting the original session's history.
    ///
    /// This method is only available if the agent advertises the `session.fork` capability.
    ///
    /// - Note: This is an **UNSTABLE** API that may change without notice.
    ///
    /// - Parameter request: The fork session request
    /// - Returns: Response with the new session ID and initial state
    /// - Throws: Error if forking fails or capability not supported
    @available(*, message: "Unstable API - may change without notice")
    public func forkSession(request: ForkSessionRequest) async throws -> ForkSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.request(
            method: "session/fork",
            params: request,
            responseType: ForkSessionResponse.self
        )
    }

    /// Fork an existing session by session ID (convenience method).
    ///
    /// - Parameters:
    ///   - sessionId: The session ID to fork from
    ///   - cwd: The working directory for the forked session
    /// - Returns: Response with the new session ID and initial state
    /// - Throws: Error if forking fails or capability not supported
    @available(*, message: "Unstable API - may change without notice")
    public func forkSession(sessionId: SessionId, cwd: String = ".") async throws -> ForkSessionResponse {
        return try await forkSession(request: ForkSessionRequest(sessionId: sessionId, cwd: cwd))
    }

    /// Resume an existing session without returning previous messages.
    ///
    /// This method is only available if the agent advertises the `session.resume` capability.
    /// Unlike `loadSession`, this does not replay the message history.
    ///
    /// - Note: This is an **UNSTABLE** API that may change without notice.
    ///
    /// - Parameter request: The resume session request
    /// - Returns: Response with initial session state
    /// - Throws: Error if resuming fails or capability not supported
    @available(*, message: "Unstable API - may change without notice")
    public func resumeSession(request: ResumeSessionRequest) async throws -> ResumeSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.request(
            method: "session/resume",
            params: request,
            responseType: ResumeSessionResponse.self
        )
    }

    /// Resume an existing session by session ID (convenience method).
    ///
    /// - Parameters:
    ///   - sessionId: The session ID to resume
    ///   - cwd: The working directory for the resumed session
    /// - Returns: Response with initial session state
    /// - Throws: Error if resuming fails or capability not supported
    @available(*, message: "Unstable API - may change without notice")
    public func resumeSession(sessionId: SessionId, cwd: String = ".") async throws -> ResumeSessionResponse {
        return try await resumeSession(request: ResumeSessionRequest(sessionId: sessionId, cwd: cwd))
    }

    /// Delete a session from history (`session/delete`).
    public func deleteSession(request: DeleteSessionRequest) async throws -> DeleteSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.deleteSession(request: request)
    }

    /// Delete a session from history by session ID (convenience method).
    public func deleteSession(sessionId: SessionId) async throws -> DeleteSessionResponse {
        return try await deleteSession(request: DeleteSessionRequest(sessionId: sessionId))
    }

    /// Close an active session (`session/close`).
    @available(*, message: "Unstable API - may change without notice")
    public func closeSession(request: CloseSessionRequest) async throws -> CloseSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.closeSession(request: request)
    }

    /// Close an active session by session ID (convenience method).
    @available(*, message: "Unstable API - may change without notice")
    public func closeSession(sessionId: SessionId) async throws -> CloseSessionResponse {
        return try await closeSession(request: CloseSessionRequest(sessionId: sessionId))
    }

    /// **UNSTABLE** - Archive a session (`session/archive`).
    public func archiveSession(request: ArchiveSessionRequest) async throws -> ArchiveSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.archiveSession(request: request)
    }

    /// **UNSTABLE** - Archive a session by session ID (convenience method).
    public func archiveSession(sessionId: SessionId) async throws -> ArchiveSessionResponse {
        return try await archiveSession(request: ArchiveSessionRequest(sessionId: sessionId))
    }

    /// **UNSTABLE** - Unarchive a session (`session/unarchive`).
    public func unarchiveSession(request: UnarchiveSessionRequest) async throws -> UnarchiveSessionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.unarchiveSession(request: request)
    }

    /// **UNSTABLE** - Unarchive a session by session ID (convenience method).
    public func unarchiveSession(sessionId: SessionId) async throws -> UnarchiveSessionResponse {
        return try await unarchiveSession(request: UnarchiveSessionRequest(sessionId: sessionId))
    }

    /// **UNSTABLE** - Query a session's lifecycle status (`session/status`).
    public func sessionStatus(request: SessionStatusRequest) async throws -> SessionStatusResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.sessionStatus(request: request)
    }

    /// **UNSTABLE** - Query a session's lifecycle status by session ID (convenience method).
    public func sessionStatus(sessionId: SessionId) async throws -> SessionStatusResponse {
        return try await sessionStatus(request: SessionStatusRequest(sessionId: sessionId))
    }

    /// **UNSTABLE** - Query available session modes and configuration options (`session/options`).
    public func sessionOptions(request: SessionOptionsRequest) async throws -> SessionOptionsResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.sessionOptions(request: request)
    }

    /// **UNSTABLE** - Set a session's display title (`session/set_title`).
    public func setSessionTitle(request: SetSessionTitleRequest) async throws -> SetSessionTitleResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.setSessionTitle(request: request)
    }

    /// **UNSTABLE** - Set a session's display title (convenience method).
    public func setSessionTitle(sessionId: SessionId, title: String) async throws -> SetSessionTitleResponse {
        return try await setSessionTitle(request: SetSessionTitleRequest(sessionId: sessionId, title: title))
    }

    // MARK: - Authentication Operations

    /// Authenticate with the agent using a specific authentication method (`authenticate`).
    public func authenticate(request: AuthenticateRequest) async throws -> AuthenticateResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.authenticate(request: request)
    }

    /// Authenticate with the agent by method ID (convenience method).
    public func authenticate(methodId: AuthMethodId) async throws -> AuthenticateResponse {
        return try await authenticate(request: AuthenticateRequest(methodId: methodId))
    }

    /// Terminate the current authenticated session (`logout`).
    public func logout(request: LogoutRequest = LogoutRequest()) async throws -> LogoutResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.logout(request: request)
    }

    /// **UNSTABLE** - Query the agent's current authentication status (`auth/status`).
    public func authStatus(request: AuthStatusRequest = AuthStatusRequest()) async throws -> AuthStatusResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.authStatus(request: request)
    }

    // MARK: - MCP-over-ACP Operations

    /// **UNSTABLE** - Send an `mcp/message` notification from client to agent for an active MCP request.
    public func sendMcpMessageNotification(_ notification: MessageMcpNotification) async throws {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        try await protocolLayer.sendMcpMessageNotification(notification: notification)
    }

    // MARK: - Session Mode (Unstable API)

    /// **UNSTABLE** - Set the mode for a session.
    ///
    /// This capability is not part of the spec yet, and may be removed or changed at any point.
    ///
    /// - Parameter request: The set mode request
    /// - Returns: Response with updated mode state
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func setSessionMode(request: SetSessionModeRequest) async throws -> SetSessionModeResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.setSessionMode(request: request)
    }

    /// **UNSTABLE** - Set the mode for a session (convenience method).
    ///
    /// - Parameters:
    ///   - sessionId: The session ID
    ///   - modeId: The mode ID to set
    /// - Returns: Response with updated mode state
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func setSessionMode(sessionId: SessionId, modeId: SessionModeId) async throws -> SetSessionModeResponse {
        return try await setSessionMode(request: SetSessionModeRequest(sessionId: sessionId, modeId: modeId))
    }

    // MARK: - Model Selection (Unstable API)

    /// **UNSTABLE** - Set the model for a session.
    ///
    /// This capability is not part of the spec yet, and may be removed or changed at any point.
    ///
    /// - Parameter request: The set model request
    /// - Returns: Response confirming the request
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func setSessionModel(request: SetSessionModelRequest) async throws -> SetSessionModelResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.setSessionModel(request: request)
    }

    // MARK: - Configuration Options (Unstable API)

    /// **UNSTABLE** - Set a configuration option for a session.
    ///
    /// This capability is not part of the spec yet, and may be removed or changed at any point.
    ///
    /// - Parameter request: The set config option request
    /// - Returns: Response with updated configuration options
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func setSessionConfigOption(
        request: SetSessionConfigOptionRequest
    ) async throws -> SetSessionConfigOptionResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.setSessionConfigOption(request: request)
    }

    // MARK: - Provider Configuration (Unstable API)

    /// **UNSTABLE** - List configurable LLM providers.
    ///
    /// - Returns: Response with provider list
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func listProviders() async throws -> ListProvidersResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.request(
            method: "providers/list",
            params: ListProvidersRequest(),
            responseType: ListProvidersResponse.self
        )
    }

    /// **UNSTABLE** - Set/replace configuration for a provider.
    ///
    /// - Parameter request: The set providers request
    /// - Returns: Response confirming the update
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func setProvider(request: SetProvidersRequest) async throws -> SetProvidersResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.request(
            method: "providers/set",
            params: request,
            responseType: SetProvidersResponse.self
        )
    }

    /// **UNSTABLE** - Disable a provider by ID.
    ///
    /// - Parameter request: The disable providers request
    /// - Returns: Response confirming the update
    /// - Throws: Error if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func disableProvider(request: DisableProvidersRequest) async throws -> DisableProvidersResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.request(
            method: "providers/disable",
            params: request,
            responseType: DisableProvidersResponse.self
        )
    }

    // MARK: - Prompt Operations

    /// Send a prompt to the agent.
    ///
    /// - Parameters:
    ///   - request: The prompt request
    ///   - timeoutSeconds: Optional timeout override in seconds (uses connection default if `nil`, or `.infinity` for no timeout)
    /// - Returns: The prompt response
    /// - Throws: Error if prompt fails
    public func prompt(
        request: PromptRequest,
        timeoutSeconds: TimeInterval? = nil
    ) async throws -> PromptResponse {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        return try await protocolLayer.prompt(request: request, timeoutSeconds: timeoutSeconds)
    }

    /// Cancel an active prompt turn for the specified session.
    ///
    /// - Parameter sessionId: The session identifier to cancel
    /// - Throws: Error if not connected or notification fails to send
    public func cancel(sessionId: SessionId) async throws {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        try await protocolLayer.sendCancel(notification: CancelNotification(sessionId: sessionId))
    }

    /// Cancel an in-flight request by its JSON-RPC request ID (`$/cancel_request`).
    public func cancelRequest(requestId: RequestId, meta: MetaField? = nil) async throws {
        guard state == .connected else {
            throw ClientError.notConnected
        }

        try await protocolLayer.sendCancelRequest(
            notification: CancelRequestNotification(requestId: requestId, meta: meta)
        )
    }

    // MARK: - Notification Handling

    /// Register notification handlers with the protocol layer.
    private func registerNotificationHandlers() async {
        await protocolLayer.onNotification(method: "session/update") { [weak self] notification in
            await self?.handleSessionUpdate(notification)
        }

        await protocolLayer.onNotification(method: "auth/status_update") { [weak self] notification in
            await self?.handleAuthStatusUpdate(notification)
        }

        await protocolLayer.onNotification(method: "elicitation/complete") { [weak self] notification in
            await self?.handleElicitationComplete(notification)
        }
    }

    /// Register request handlers for agent->client requests.
    private func registerRequestHandlers() async {
        // Register handler for permission requests if client supports session operations
        if let sessionOps = client as? ClientSessionOperations {
            await protocolLayer.onRequest(
                method: "session/request_permission",
                requestType: RequestPermissionRequest.self
            ) { request in
                // Call the client's permission handler
                let response = try await sessionOps.requestPermissions(
                    toolCall: request.toolCall,
                    permissions: request.options,
                    meta: request._meta
                )

                return response
            }
        }

        // Register file system handlers if client supports them (both ACP v1 snake_case and legacy camelCase)
        if let fsOps = client as? FileSystemOperations {
            let readHandler: @Sendable (ReadTextFileRequest) async throws -> ReadTextFileResponse = { request in
                try await fsOps.readTextFile(
                    path: request.path,
                    line: request.line,
                    limit: request.limit,
                    meta: request._meta
                )
            }
            let writeHandler: @Sendable (WriteTextFileRequest) async throws -> WriteTextFileResponse = { request in
                try await fsOps.writeTextFile(
                    path: request.path,
                    content: request.content,
                    meta: request._meta
                )
            }

            await protocolLayer.onRequest(
                method: "fs/read_text_file",
                requestType: ReadTextFileRequest.self,
                handler: readHandler
            )
            await protocolLayer.onRequest(
                method: "fs/readTextFile",
                requestType: ReadTextFileRequest.self,
                handler: readHandler
            )
            await protocolLayer.onRequest(
                method: "fs/write_text_file",
                requestType: WriteTextFileRequest.self,
                handler: writeHandler
            )
            await protocolLayer.onRequest(
                method: "fs/writeTextFile",
                requestType: WriteTextFileRequest.self,
                handler: writeHandler
            )
        }

        // Register terminal handlers if client supports them (both ACP v1 snake_case and legacy camelCase)
        if let termOps = client as? TerminalOperations {
            await protocolLayer.onRequest(
                method: "terminal/create",
                requestType: CreateTerminalRequest.self
            ) { request in
                try await termOps.terminalCreate(request: request)
            }
            await protocolLayer.onRequest(
                method: "terminal/output",
                requestType: TerminalOutputRequest.self
            ) { request in
                try await termOps.terminalOutput(
                    sessionId: request.sessionId,
                    terminalId: request.terminalId,
                    meta: request._meta
                )
            }
            await protocolLayer.onRequest(
                method: "terminal/release",
                requestType: ReleaseTerminalRequest.self
            ) { request in
                try await termOps.terminalRelease(
                    sessionId: request.sessionId,
                    terminalId: request.terminalId,
                    meta: request._meta
                )
            }
            let waitHandler: @Sendable (WaitForTerminalExitRequest) async throws -> WaitForTerminalExitResponse = { request in
                try await termOps.terminalWaitForExit(
                    sessionId: request.sessionId,
                    terminalId: request.terminalId,
                    meta: request._meta
                )
            }
            await protocolLayer.onRequest(
                method: "terminal/wait_for_exit",
                requestType: WaitForTerminalExitRequest.self,
                handler: waitHandler
            )
            await protocolLayer.onRequest(
                method: "terminal/waitForExit",
                requestType: WaitForTerminalExitRequest.self,
                handler: waitHandler
            )
            await protocolLayer.onRequest(
                method: "terminal/kill",
                requestType: KillTerminalCommandRequest.self
            ) { request in
                try await termOps.terminalKill(
                    sessionId: request.sessionId,
                    terminalId: request.terminalId,
                    meta: request._meta
                )
            }
        }

        // Register elicitation handler if client supports ElicitationOperations
        if let elicitationOps = client as? ElicitationOperations {
            await protocolLayer.onRequest(
                method: "elicitation/create",
                requestType: CreateElicitationRequest.self
            ) { request in
                try await elicitationOps.createElicitation(request: request)
            }
        }

        // Register MCP-over-ACP handler if client supports McpOperations
        if let mcpOps = client as? McpOperations {
            await protocolLayer.onRequest(
                method: "mcp/message",
                requestType: MessageMcpRequest.self
            ) { request in
                try await mcpOps.handleMcpMessage(request: request)
            }
        }
    }

    /// Handle a session update notification.
    private func handleSessionUpdate(_ notification: JsonRpcNotification) async {
        guard let params = notification.params else { return }

        do {
            let data = try JSONEncoder().encode(params)

            // The notification params have structure: { "sessionId": "...", "update": { ... } }
            // We need to extract the "update" field which contains the actual SessionUpdate
            struct NotificationParams: Codable {
                let sessionId: String
                let update: SessionUpdate
            }

            let notificationParams = try JSONDecoder().decode(NotificationParams.self, from: data)
            await client.onSessionUpdate(sessionId: SessionId(value: notificationParams.sessionId), notificationParams.update)
        } catch {
            // Log decode errors only if debugging
            #if DEBUG
            print("⚠️ Failed to decode session update: \(error)")
            if let data = try? JSONEncoder().encode(params),
               let jsonString = String(data: data, encoding: .utf8) {
                print("⚠️ Raw params: \(jsonString)")
            }
            #endif
        }
    }

    /// Handle an `auth/status_update` notification.
    private func handleAuthStatusUpdate(_ notification: JsonRpcNotification) async {
        guard let params = notification.params else { return }

        do {
            let data = try JSONEncoder().encode(params)
            let update = try JSONDecoder().decode(AuthStatusUpdateNotification.self, from: data)
            await client.onAuthStatusUpdate(update)
        } catch {
            #if DEBUG
            print("⚠️ Failed to decode auth/status_update: \(error)")
            #endif
        }
    }

    /// Handle an `elicitation/complete` notification.
    private func handleElicitationComplete(_ notification: JsonRpcNotification) async {
        guard let params = notification.params else { return }

        do {
            let data = try JSONEncoder().encode(params)
            let completion = try JSONDecoder().decode(CompleteElicitationNotification.self, from: data)
            if let elicitationOps = client as? ElicitationOperations {
                await elicitationOps.onElicitationComplete(completion)
            } else {
                await client.onElicitationComplete(completion)
            }
        } catch {
            #if DEBUG
            print("⚠️ Failed to decode elicitation/complete: \(error)")
            #endif
        }
    }
}
