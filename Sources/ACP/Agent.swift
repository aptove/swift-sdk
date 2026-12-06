import ACPModel
import Foundation

/// Protocol for implementing ACP agents.
///
/// Agents process prompts from clients and can manage sessions.
/// Implement this protocol to create a custom ACP agent.
///
/// ## Required Methods
/// - `capabilities`: Agent capabilities to advertise during initialization
/// - `createSession(request:)`: Handle new session creation
/// - `handlePrompt(request:context:)`: Process prompts and return responses
///
/// ## Optional Methods
/// - `loadSession(request:)`: Load an existing session (requires loadSession capability)
/// - `forkSession(request:)`: Fork an existing session
/// - `resumeSession(request:)`: Resume an existing session
/// - `setSessionMode(request:)`: Change session mode
///
/// ## Example Implementation
///
/// ```swift
/// struct EchoAgent: Agent {
///     var capabilities: AgentCapabilities {
///         AgentCapabilities(sessions: SessionsCapability())
///     }
///
///     var info: Implementation? {
///         Implementation(name: "EchoAgent", version: "1.0")
///     }
///
///     func createSession(request: NewSessionRequest) async throws -> NewSessionResponse {
///         return NewSessionResponse(sessionId: SessionId())
///     }
///
///     func handlePrompt(request: PromptRequest, context: AgentContext) async throws -> PromptResponse {
///         // Echo agent sends the prompt back as a message
///         try await context.sendTextMessage("You said: \(request.prompt)")
///         return PromptResponse(stopReason: .endTurn)
///     }
/// }
/// ```
public protocol Agent: Sendable {
    /// Capabilities advertised by this agent during initialization.
    var capabilities: AgentCapabilities { get }

    /// Optional implementation information for this agent.
    var info: Implementation? { get }

    /// Optional authentication methods advertised during initialization.
    var authMethods: [AuthMethod]? { get }

    /// Create a new session.
    ///
    /// - Parameter request: Session creation parameters
    /// - Returns: Response with the new session ID and initial state
    /// - Throws: Error if session creation fails
    func createSession(request: NewSessionRequest) async throws -> NewSessionResponse

    /// Load an existing session.
    ///
    /// Default implementation throws NotImplementedError.
    ///
    /// - Parameter request: Session load parameters
    /// - Returns: Response with session state
    /// - Throws: Error if session loading fails
    func loadSession(request: LoadSessionRequest) async throws -> LoadSessionResponse

    /// Process a prompt from the client.
    ///
    /// This is the legacy method without context. Override `handlePrompt(request:context:)`
    /// to access client operations during prompt handling.
    ///
    /// - Parameter request: The prompt request with session ID and content
    /// - Returns: Response indicating completion status
    /// - Throws: Error if prompt processing fails
    func handlePrompt(request: PromptRequest) async throws -> PromptResponse

    /// Process a prompt from the client with access to client operations.
    ///
    /// Override this method to access file system, terminal, and permission operations
    /// on the client during prompt handling.
    ///
    /// - Parameters:
    ///   - request: The prompt request with session ID and content
    ///   - context: Context providing access to client operations
    /// - Returns: Response indicating completion status
    /// - Throws: Error if prompt processing fails
    func handlePrompt(request: PromptRequest, context: AgentContext) async throws -> PromptResponse

    // MARK: - Unstable API Methods

    /// **UNSTABLE** - List existing sessions.
    ///
    /// Default implementation throws not implemented error.
    /// Requires `sessionCapabilities.list` capability to be advertised.
    ///
    /// - Parameter request: The list sessions request
    /// - Returns: Response with paginated session list
    /// - Throws: Error if the request fails
    func listSessions(request: ListSessionsRequest) async throws -> ListSessionsResponse

    /// **UNSTABLE** - Fork an existing session.
    ///
    /// Creates a new session based on an existing session's context.
    /// Default implementation throws not implemented error.
    /// Requires `sessionCapabilities.fork` capability to be advertised.
    ///
    /// - Parameter request: The fork session request
    /// - Returns: Response with new session info
    /// - Throws: Error if the request fails
    func forkSession(request: ForkSessionRequest) async throws -> ForkSessionResponse

    /// **UNSTABLE** - Resume an existing session.
    ///
    /// Resumes a session without replaying message history.
    /// Default implementation throws not implemented error.
    /// Requires `sessionCapabilities.resume` capability to be advertised.
    ///
    /// - Parameter request: The resume session request
    /// - Returns: Response with session state
    /// - Throws: Error if the request fails
    func resumeSession(request: ResumeSessionRequest) async throws -> ResumeSessionResponse

    /// **UNSTABLE** - Set the mode for a session.
    ///
    /// Default implementation throws not implemented error.
    ///
    /// - Parameter request: The set mode request
    /// - Returns: Response confirming the mode change
    /// - Throws: Error if the request fails
    func setSessionMode(request: SetSessionModeRequest) async throws -> SetSessionModeResponse

    /// **UNSTABLE** - Set the model for a session.
    ///
    /// Default implementation throws not implemented error.
    ///
    /// - Parameter request: The set model request
    /// - Returns: Response confirming the request
    /// - Throws: Error if the request fails
    func setSessionModel(request: SetSessionModelRequest) async throws -> SetSessionModelResponse

    /// **UNSTABLE** - Set a configuration option for a session.
    ///
    /// Default implementation throws not implemented error.
    ///
    /// - Parameter request: The set config option request
    /// - Returns: Response with updated config options
    /// - Throws: Error if the request fails
    func setSessionConfigOption(request: SetSessionConfigOptionRequest) async throws -> SetSessionConfigOptionResponse

    /// **UNSTABLE** - Logout the current user.
    ///
    /// Terminates the current authenticated session.
    /// Default implementation throws not implemented error.
    /// Requires `auth.logout` capability to be advertised.
    ///
    /// - Parameter request: The logout request
    /// - Returns: Response confirming the logout
    /// - Throws: Error if the request fails
    func logout(request: LogoutRequest) async throws -> LogoutResponse

    /// **UNSTABLE** - Close an existing session.
    ///
    /// Default implementation throws not implemented error.
    /// Requires `sessionCapabilities.close` capability to be advertised.
    ///
    /// - Parameter request: The close session request
    /// - Returns: Response confirming the session was closed
    /// - Throws: Error if the request fails
    func closeSession(request: CloseSessionRequest) async throws -> CloseSessionResponse

    /// Authenticate with the agent (`authenticate`).
    func authenticate(request: AuthenticateRequest) async throws -> AuthenticateResponse

    /// **UNSTABLE** - Query authentication status (`auth/status`).
    func authStatus(request: AuthStatusRequest) async throws -> AuthStatusResponse

    /// Delete a session from history (`session/delete`).
    func deleteSession(request: DeleteSessionRequest) async throws -> DeleteSessionResponse

    /// **UNSTABLE** - Archive a session (`session/archive`).
    func archiveSession(request: ArchiveSessionRequest) async throws -> ArchiveSessionResponse

    /// **UNSTABLE** - Unarchive a session (`session/unarchive`).
    func unarchiveSession(request: UnarchiveSessionRequest) async throws -> UnarchiveSessionResponse

    /// **UNSTABLE** - Query session lifecycle status (`session/status`).
    func sessionStatus(request: SessionStatusRequest) async throws -> SessionStatusResponse

    /// **UNSTABLE** - Query available session modes and config options (`session/options`).
    func sessionOptions(request: SessionOptionsRequest) async throws -> SessionOptionsResponse

    /// **UNSTABLE** - Set a session's display title (`session/set_title`).
    func setSessionTitle(request: SetSessionTitleRequest) async throws -> SetSessionTitleResponse

    /// Called after the session creation response has been sent to the client.
    ///
    /// Use this to send initial notifications (e.g., `AvailableCommandsUpdate`)
    /// without blocking the session creation response.
    ///
    /// - Parameters:
    ///   - sessionId: The ID of the newly created session
    ///   - context: Context providing access to client operations
    func postInitialize(sessionId: SessionId, context: AgentContext) async

    /// Handle a `session/cancel` notification from the client.
    func handleCancel(notification: CancelNotification) async

    /// Handle a `$/cancel_request` notification from the client.
    func handleCancelRequest(notification: CancelRequestNotification) async

    /// **UNSTABLE** - Handle an incoming `mcp/message` notification from the client.
    func handleMcpMessageNotification(_ notification: MessageMcpNotification) async

    /// **UNSTABLE** - List configurable LLM providers.
    ///
    /// Default implementation throws not implemented error.
    /// Requires `providers` capability to be advertised.
    ///
    /// - Parameter request: The list providers request
    /// - Returns: Response with provider list
    /// - Throws: Error if the request fails
    func listProviders(request: ListProvidersRequest) async throws -> ListProvidersResponse

    /// **UNSTABLE** - Set/replace configuration for a provider.
    ///
    /// Default implementation throws not implemented error.
    /// Requires `providers` capability to be advertised.
    ///
    /// - Parameter request: The set providers request
    /// - Returns: Response confirming the update
    /// - Throws: Error if the request fails
    func setProvider(request: SetProvidersRequest) async throws -> SetProvidersResponse

    /// **UNSTABLE** - Disable a provider.
    ///
    /// Default implementation throws not implemented error.
    /// Requires `providers` capability to be advertised.
    ///
    /// - Parameter request: The disable providers request
    /// - Returns: Response confirming the update
    /// - Throws: Error if the request fails
    func disableProvider(request: DisableProvidersRequest) async throws -> DisableProvidersResponse

    /// **UNSTABLE** - Start a NES (Next Edit Suggestions) session.
    ///
    /// Default implementation throws not implemented error.
    ///
    /// - Parameter request: The start NES request
    /// - Returns: Response with NES session details
    /// - Throws: Error if the request fails
    func startNes(request: StartNesRequest) async throws -> StartNesResponse

    /// **UNSTABLE** - Close a NES session.
    ///
    /// Default implementation throws not implemented error.
    ///
    /// - Parameter request: The close NES request
    /// - Returns: Response confirming the NES session was closed
    /// - Throws: Error if the request fails
    func closeNes(request: CloseNesRequest) async throws -> CloseNesResponse

    /// **UNSTABLE** - Request NES suggestions.
    ///
    /// Default implementation throws not implemented error.
    ///
    /// - Parameter request: The suggest NES request
    /// - Returns: Response with suggestions
    /// - Throws: Error if the request fails
    func suggestNes(request: SuggestNesRequest) async throws -> SuggestNesResponse
}

// MARK: - Default Implementations

public extension Agent {
    /// Default info is nil.
    var info: Implementation? { nil }

    /// Default authMethods is nil.
    var authMethods: [AuthMethod]? { nil }

    /// Default load session implementation throws not implemented error.
    func loadSession(request: LoadSessionRequest) async throws -> LoadSessionResponse {
        throw AgentError.notImplemented(method: "loadSession")
    }

    /// Default handlePrompt without context - calls the context version with a nil-like context.
    /// Agents should override the context version for full functionality.
    func handlePrompt(request: PromptRequest) async throws -> PromptResponse {
        throw AgentError.notImplemented(method: "handlePrompt")
    }

    /// Default handlePrompt with context - calls the legacy version without context.
    /// This provides backwards compatibility.
    func handlePrompt(request: PromptRequest, context: AgentContext) async throws -> PromptResponse {
        return try await handlePrompt(request: request)
    }

    /// Default list sessions implementation throws not implemented error.
    func listSessions(request: ListSessionsRequest) async throws -> ListSessionsResponse {
        throw AgentError.notImplemented(method: "listSessions")
    }

    /// Default fork session implementation throws not implemented error.
    func forkSession(request: ForkSessionRequest) async throws -> ForkSessionResponse {
        throw AgentError.notImplemented(method: "forkSession")
    }

    /// Default resume session implementation throws not implemented error.
    func resumeSession(request: ResumeSessionRequest) async throws -> ResumeSessionResponse {
        throw AgentError.notImplemented(method: "resumeSession")
    }

    /// Default set session mode implementation throws not implemented error.
    func setSessionMode(request: SetSessionModeRequest) async throws -> SetSessionModeResponse {
        throw AgentError.notImplemented(method: "setSessionMode")
    }

    /// Default set session model implementation throws not implemented error.
    func setSessionModel(request: SetSessionModelRequest) async throws -> SetSessionModelResponse {
        throw AgentError.notImplemented(method: "setSessionModel")
    }

    /// Default set session config option implementation throws not implemented error.
    func setSessionConfigOption(request: SetSessionConfigOptionRequest) async throws -> SetSessionConfigOptionResponse {
        throw AgentError.notImplemented(method: "setSessionConfigOption")
    }

    /// Default logout implementation throws not implemented error.
    func logout(request: LogoutRequest) async throws -> LogoutResponse {
        throw AgentError.notImplemented(method: "logout")
    }

    /// Default close session implementation throws not implemented error.
    func closeSession(request: CloseSessionRequest) async throws -> CloseSessionResponse {
        throw AgentError.notImplemented(method: "closeSession")
    }

    /// Default authenticate implementation throws not implemented error.
    func authenticate(request: AuthenticateRequest) async throws -> AuthenticateResponse {
        throw AgentError.notImplemented(method: "authenticate")
    }

    /// Default auth status implementation throws not implemented error.
    func authStatus(request: AuthStatusRequest) async throws -> AuthStatusResponse {
        throw AgentError.notImplemented(method: "auth/status")
    }

    /// Default delete session implementation throws not implemented error.
    func deleteSession(request: DeleteSessionRequest) async throws -> DeleteSessionResponse {
        throw AgentError.notImplemented(method: "session/delete")
    }

    /// Default archive session implementation throws not implemented error.
    func archiveSession(request: ArchiveSessionRequest) async throws -> ArchiveSessionResponse {
        throw AgentError.notImplemented(method: "session/archive")
    }

    /// Default unarchive session implementation throws not implemented error.
    func unarchiveSession(request: UnarchiveSessionRequest) async throws -> UnarchiveSessionResponse {
        throw AgentError.notImplemented(method: "session/unarchive")
    }

    /// Default session status implementation throws not implemented error.
    func sessionStatus(request: SessionStatusRequest) async throws -> SessionStatusResponse {
        throw AgentError.notImplemented(method: "session/status")
    }

    /// Default session options implementation throws not implemented error.
    func sessionOptions(request: SessionOptionsRequest) async throws -> SessionOptionsResponse {
        throw AgentError.notImplemented(method: "session/options")
    }

    /// Default set session title implementation throws not implemented error.
    func setSessionTitle(request: SetSessionTitleRequest) async throws -> SetSessionTitleResponse {
        throw AgentError.notImplemented(method: "session/set_title")
    }

    /// Default postInitialize does nothing.
    func postInitialize(sessionId: SessionId, context: AgentContext) async {}

    /// Default cancel notification handler does nothing.
    func handleCancel(notification: CancelNotification) async {}

    /// Default cancel request notification handler does nothing.
    func handleCancelRequest(notification: CancelRequestNotification) async {}

    /// Default MCP message notification handler does nothing.
    func handleMcpMessageNotification(_ notification: MessageMcpNotification) async {}

    /// Default list providers implementation throws not implemented error.
    func listProviders(request: ListProvidersRequest) async throws -> ListProvidersResponse {
        throw AgentError.notImplemented(method: "listProviders")
    }

    /// Default set provider implementation throws not implemented error.
    func setProvider(request: SetProvidersRequest) async throws -> SetProvidersResponse {
        throw AgentError.notImplemented(method: "setProvider")
    }

    /// Default disable provider implementation throws not implemented error.
    func disableProvider(request: DisableProvidersRequest) async throws -> DisableProvidersResponse {
        throw AgentError.notImplemented(method: "disableProvider")
    }

    /// Default start NES implementation throws not implemented error.
    func startNes(request: StartNesRequest) async throws -> StartNesResponse {
        throw AgentError.notImplemented(method: "startNes")
    }

    /// Default close NES implementation throws not implemented error.
    func closeNes(request: CloseNesRequest) async throws -> CloseNesResponse {
        throw AgentError.notImplemented(method: "closeNes")
    }

    /// Default suggest NES implementation throws not implemented error.
    func suggestNes(request: SuggestNesRequest) async throws -> SuggestNesResponse {
        throw AgentError.notImplemented(method: "suggestNes")
    }
}

// MARK: - Agent Errors

/// Errors that agents can throw.
public enum AgentError: Error, Sendable, LocalizedError, JsonRpcErrorConvertible {
    /// The requested method is not implemented by this agent.
    case notImplemented(method: String)

    /// The session was not found.
    case sessionNotFound(SessionId)

    /// Invalid request parameters.
    case invalidParams(String)

    /// Internal agent error.
    case internalError(String)

    public var errorDescription: String? {
        switch self {
        case .notImplemented(let method):
            return "Method not implemented: \(method)"
        case .sessionNotFound(let id):
            return "Session not found: \(id)"
        case .invalidParams(let message):
            return "Invalid parameters: \(message)"
        case .internalError(let message):
            return "Internal error: \(message)"
        }
    }

    /// JSON-RPC error code for this error.
    public var errorCode: Int {
        switch self {
        case .notImplemented:
            return -32601 // Method not found
        case .sessionNotFound:
            return -32001 // Resource not found (ACP-specific)
        case .invalidParams:
            return -32602 // Invalid params
        case .internalError:
            return -32603 // Internal error
        }
    }
}
