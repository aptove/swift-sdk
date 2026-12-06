import ACPModel
import Foundation

// MARK: - Protocol Typed Method Extensions

extension Protocol {
    /// Send an initialize request to establish connection and negotiate capabilities.
    ///
    /// - Parameter request: The initialization request parameters
    /// - Returns: The initialization response with negotiated capabilities
    /// - Throws: ProtocolError if the request fails
    public func initialize(request: InitializeRequest) async throws -> InitializeResponse {
        let response = try await sendRequest(method: "initialize", params: request)
        return try decodeResult(response.result, as: InitializeResponse.self)
    }

    /// Create a new session with the agent.
    ///
    /// - Parameter request: Session creation parameters
    /// - Returns: Information about the created session
    /// - Throws: ProtocolError if the request fails
    public func createSession(request: NewSessionRequest) async throws -> NewSessionResponse {
        let response = try await sendRequest(method: "session/new", params: request)
        return try decodeResult(response.result, as: NewSessionResponse.self)
    }

    /// Load an existing session.
    ///
    /// - Parameter request: Session load parameters
    /// - Returns: Information about the loaded session
    /// - Throws: ProtocolError if the request fails
    public func loadSession(request: LoadSessionRequest) async throws -> LoadSessionResponse {
        let response = try await sendRequest(method: "session/load", params: request)
        return try decodeResult(response.result, as: LoadSessionResponse.self)
    }

    /// Send a prompt to the agent for processing.
    ///
    /// - Parameters:
    ///   - request: Prompt parameters including session ID and prompt content
    ///   - timeoutSeconds: Optional timeout override in seconds (uses `Protocol` default if `nil`, or `.infinity` for no timeout)
    /// - Returns: The agent's response
    /// - Throws: ProtocolError if the request fails
    public func prompt(
        request: PromptRequest,
        timeoutSeconds: TimeInterval? = nil
    ) async throws -> PromptResponse {
        let response = try await sendRequest(
            method: "session/prompt",
            params: request,
            timeoutSeconds: timeoutSeconds
        )
        return try decodeResult(response.result, as: PromptResponse.self)
    }

    /// Set the session mode.
    ///
    /// - Parameter request: Session mode change parameters
    /// - Returns: Response confirming the request
    /// - Throws: ProtocolError if the request fails
    public func setSessionMode(request: SetSessionModeRequest) async throws -> SetSessionModeResponse {
        let response = try await sendRequest(method: "session/set_mode", params: request)
        return try decodeResult(response.result, as: SetSessionModeResponse.self)
    }

    /// Send a cancel notification for a session.
    ///
    /// - Parameter notification: Cancel notification with session ID
    /// - Throws: ProtocolError if the notification fails to send
    public func sendCancel(notification: CancelNotification) async throws {
        try await sendNotification(method: "session/cancel", params: notification)
    }

    /// Send a cancel request notification to cancel a specific request.
    ///
    /// - Parameter notification: Cancel request notification with request ID
    /// - Throws: ProtocolError if the notification fails to send
    public func sendCancelRequest(notification: CancelRequestNotification) async throws {
        try await sendNotification(method: "$/cancel_request", params: notification)
    }

    /// Authenticate with the agent using a specific method.
    ///
    /// - Parameter request: Authentication request parameters
    /// - Returns: Authentication response
    /// - Throws: ProtocolError if the request fails
    public func authenticate(request: AuthenticateRequest) async throws -> AuthenticateResponse {
        let response = try await sendRequest(method: "authenticate", params: request)
        return try decodeResult(response.result, as: AuthenticateResponse.self)
    }

    /// Terminate the current authenticated session (`logout`).
    public func logout(request: LogoutRequest = LogoutRequest()) async throws -> LogoutResponse {
        let response = try await sendRequest(method: "logout", params: request)
        return try decodeResult(response.result, as: LogoutResponse.self)
    }

    /// **UNSTABLE** - Query the agent's authentication status (`auth/status`).
    public func authStatus(request: AuthStatusRequest = AuthStatusRequest()) async throws -> AuthStatusResponse {
        let response = try await sendRequest(method: "auth/status", params: request)
        return try decodeResult(response.result, as: AuthStatusResponse.self)
    }

    /// **UNSTABLE** - Send an authentication status update notification (`auth/status_update`).
    public func sendAuthStatusUpdate(notification: AuthStatusUpdateNotification) async throws {
        try await sendNotification(method: "auth/status_update", params: notification)
    }

    /// **UNSTABLE**
    ///
    /// Set the model for a session.
    ///
    /// - Parameter request: Model change parameters
    /// - Returns: Response confirming the request
    /// - Throws: ProtocolError if the request fails
    public func setSessionModel(request: SetSessionModelRequest) async throws -> SetSessionModelResponse {
        let response = try await sendRequest(method: "session/set_model", params: request)
        return try decodeResult(response.result, as: SetSessionModelResponse.self)
    }

    /// **UNSTABLE**
    ///
    /// Set a configuration option for a session.
    ///
    /// - Parameter request: Config option change parameters
    /// - Returns: Response with updated config options
    /// - Throws: ProtocolError if the request fails
    public func setSessionConfigOption(
        request: SetSessionConfigOptionRequest
    ) async throws -> SetSessionConfigOptionResponse {
        let response = try await sendRequest(method: "session/set_config_option", params: request)
        return try decodeResult(response.result, as: SetSessionConfigOptionResponse.self)
    }

    // MARK: - Unstable Session Operations

    /// **UNSTABLE**
    ///
    /// List existing sessions from the agent.
    ///
    /// - Parameter request: List sessions request with optional filters
    /// - Returns: Response with session list and pagination cursor
    /// - Throws: ProtocolError if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func listSessions(request: ListSessionsRequest) async throws -> ListSessionsResponse {
        let response = try await sendRequest(method: "session/list", params: request)
        return try decodeResult(response.result, as: ListSessionsResponse.self)
    }

    /// **UNSTABLE**
    ///
    /// Fork an existing session to create a new independent session.
    ///
    /// - Parameter request: Fork session request
    /// - Returns: Response with new session ID and initial state
    /// - Throws: ProtocolError if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func forkSession(request: ForkSessionRequest) async throws -> ForkSessionResponse {
        let response = try await sendRequest(method: "session/fork", params: request)
        return try decodeResult(response.result, as: ForkSessionResponse.self)
    }

    /// **UNSTABLE**
    ///
    /// Resume an existing session without returning previous messages.
    ///
    /// - Parameter request: Resume session request
    /// - Returns: Response with initial session state
    /// - Throws: ProtocolError if the request fails
    @available(*, message: "Unstable API - may change without notice")
    public func resumeSession(request: ResumeSessionRequest) async throws -> ResumeSessionResponse {
        let response = try await sendRequest(method: "session/resume", params: request)
        return try decodeResult(response.result, as: ResumeSessionResponse.self)
    }

    /// Delete a session from history (`session/delete`).
    public func deleteSession(request: DeleteSessionRequest) async throws -> DeleteSessionResponse {
        let response = try await sendRequest(method: "session/delete", params: request)
        return try decodeResult(response.result, as: DeleteSessionResponse.self)
    }

    /// Close an active session (`session/close`).
    @available(*, message: "Unstable API - may change without notice")
    public func closeSession(request: CloseSessionRequest) async throws -> CloseSessionResponse {
        let response = try await sendRequest(method: "session/close", params: request)
        return try decodeResult(response.result, as: CloseSessionResponse.self)
    }

    /// **UNSTABLE** - Archive a session (`session/archive`).
    public func archiveSession(request: ArchiveSessionRequest) async throws -> ArchiveSessionResponse {
        let response = try await sendRequest(method: "session/archive", params: request)
        return try decodeResult(response.result, as: ArchiveSessionResponse.self)
    }

    /// **UNSTABLE** - Unarchive a session (`session/unarchive`).
    public func unarchiveSession(request: UnarchiveSessionRequest) async throws -> UnarchiveSessionResponse {
        let response = try await sendRequest(method: "session/unarchive", params: request)
        return try decodeResult(response.result, as: UnarchiveSessionResponse.self)
    }

    /// **UNSTABLE** - Query session lifecycle status (`session/status`).
    public func sessionStatus(request: SessionStatusRequest) async throws -> SessionStatusResponse {
        let response = try await sendRequest(method: "session/status", params: request)
        return try decodeResult(response.result, as: SessionStatusResponse.self)
    }

    /// **UNSTABLE** - Query available session modes and config options (`session/options`).
    public func sessionOptions(request: SessionOptionsRequest) async throws -> SessionOptionsResponse {
        let response = try await sendRequest(method: "session/options", params: request)
        return try decodeResult(response.result, as: SessionOptionsResponse.self)
    }

    /// **UNSTABLE** - Update a session's display title (`session/set_title`).
    public func setSessionTitle(request: SetSessionTitleRequest) async throws -> SetSessionTitleResponse {
        let response = try await sendRequest(method: "session/set_title", params: request)
        return try decodeResult(response.result, as: SetSessionTitleResponse.self)
    }

    // MARK: - Providers

    /// **UNSTABLE** - List configurable LLM providers (`providers/list`).
    public func listProviders(request: ListProvidersRequest = ListProvidersRequest()) async throws -> ListProvidersResponse {
        let response = try await sendRequest(method: "providers/list", params: request)
        return try decodeResult(response.result, as: ListProvidersResponse.self)
    }

    /// **UNSTABLE** - Set/replace configuration for a provider (`providers/set`).
    public func setProvider(request: SetProvidersRequest) async throws -> SetProvidersResponse {
        let response = try await sendRequest(method: "providers/set", params: request)
        return try decodeResult(response.result, as: SetProvidersResponse.self)
    }

    /// **UNSTABLE** - Disable a provider (`providers/disable`).
    public func disableProvider(request: DisableProvidersRequest) async throws -> DisableProvidersResponse {
        let response = try await sendRequest(method: "providers/disable", params: request)
        return try decodeResult(response.result, as: DisableProvidersResponse.self)
    }

    // MARK: - MCP-over-ACP & Elicitation

    /// **UNSTABLE** - Send an `mcp/message` request (agent -> client).
    public func sendMcpMessage(request: MessageMcpRequest) async throws -> MessageMcpResponse {
        let response = try await sendRequest(method: "mcp/message", params: request)
        return try decodeResult(response.result, as: MessageMcpResponse.self)
    }

    /// **UNSTABLE** - Send an `mcp/message` notification (client -> agent).
    public func sendMcpMessageNotification(notification: MessageMcpNotification) async throws {
        try await sendNotification(method: "mcp/message", params: notification)
    }

    /// Send an `elicitation/create` request (agent -> client).
    public func createElicitation(request: CreateElicitationRequest) async throws -> CreateElicitationResponse {
        let response = try await sendRequest(method: "elicitation/create", params: request)
        return try decodeResult(response.result, as: CreateElicitationResponse.self)
    }

    /// Send an `elicitation/complete` notification (agent -> client).
    public func completeElicitation(notification: CompleteElicitationNotification) async throws {
        try await sendNotification(method: "elicitation/complete", params: notification)
    }

    // MARK: - Generic Request

    /// Send a typed request and decode the response.
    ///
    /// - Parameters:
    ///   - method: The JSON-RPC method name
    ///   - params: Request parameters (must be Encodable)
    ///   - responseType: The expected response type
    /// - Returns: Decoded response
    /// - Throws: ProtocolError if the request fails
    public func request<P: Encodable, R: Decodable>(
        method: String,
        params: P,
        responseType: R.Type
    ) async throws -> R {
        let response = try await sendRequest(method: method, params: params)
        return try decodeResult(response.result, as: R.self)
    }

    // MARK: - Request Handlers

    /// Register a typed handler for incoming requests from the agent.
    ///
    /// - Parameters:
    ///   - method: The method name to handle
    ///   - requestType: The type to decode request params as
    ///   - handler: The handler that processes the request and returns a response
    public func onRequest<P: Decodable, R: Encodable>(
        method: String,
        requestType: P.Type,
        handler: @escaping @Sendable (P) async throws -> R
    ) {
        onRequest(method: method) { request in
            // Decode request params
            let params: P
            if let paramsValue = request.params {
                let data = try JSONEncoder().encode(paramsValue)
                params = try JSONDecoder().decode(P.self, from: data)
            } else {
                throw ProtocolError.decodingFailed(underlying: NSError(
                    domain: "ACP",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Missing required params"]
                ))
            }

            // Execute handler
            let result = try await handler(params)

            // Encode result as JsonValue
            let data = try JSONEncoder().encode(result)
            return try JSONDecoder().decode(JsonValue.self, from: data)
        }
    }

    // MARK: - Helper Methods

    /// Decode a JsonValue result into a specific type.
    private func decodeResult<T: Decodable>(_ result: JsonValue, as type: T.Type) throws -> T {
        let data = try JSONEncoder().encode(result)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw ProtocolError.decodingFailed(underlying: error)
        }
    }
}
