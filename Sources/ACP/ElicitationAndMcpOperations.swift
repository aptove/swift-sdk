import ACPModel
import Foundation

// MARK: - ElicitationOperations

/// Protocol for client-side elicitation operations that agents can invoke on clients.
///
/// Clients that advertise `elicitation` in ``ClientCapabilities`` conform to this protocol
/// to handle `elicitation/create` requests and `elicitation/complete` notifications.
public protocol ElicitationOperations: Sendable {
    /// Handle an incoming `elicitation/create` request from the agent.
    ///
    /// - Parameter request: The elicitation request (form or URL mode, session or request scoped)
    /// - Returns: The user's response (`accept`, `decline`, or `cancel`)
    func createElicitation(request: CreateElicitationRequest) async throws -> CreateElicitationResponse

    /// Handle an incoming `elicitation/complete` notification from the agent.
    ///
    /// Default implementation does nothing.
    ///
    /// - Parameter notification: The completion notification for a URL-mode elicitation
    func onElicitationComplete(_ notification: CompleteElicitationNotification) async
}

public extension ElicitationOperations {
    func createElicitation(request: CreateElicitationRequest) async throws -> CreateElicitationResponse {
        throw ClientError.notImplemented("createElicitation - Client must handle elicitation/create requests")
    }

    func onElicitationComplete(_ notification: CompleteElicitationNotification) async {}
}

// MARK: - McpOperations

/// **UNSTABLE** - Protocol for client-side MCP-over-ACP message handling.
///
/// Clients that provide MCP servers via ``AcpMcpServer`` conform to this protocol
/// to handle incoming `mcp/message` requests from the agent.
public protocol McpOperations: Sendable {
    /// Handle an incoming `mcp/message` request from the agent.
    ///
    /// - Parameter request: The MCP-over-ACP request envelope
    /// - Returns: The MCP-over-ACP response carrying either a result or an `McpError`
    func handleMcpMessage(request: MessageMcpRequest) async throws -> MessageMcpResponse
}

public extension McpOperations {
    func handleMcpMessage(request: MessageMcpRequest) async throws -> MessageMcpResponse {
        throw ClientError.notImplemented("handleMcpMessage - Client must handle mcp/message requests")
    }
}
