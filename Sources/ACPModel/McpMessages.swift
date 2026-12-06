import Foundation

// MARK: - MCP-over-ACP Message Types (v1-unstable)

/// **UNSTABLE** - Correlation identifier for an MCP-over-ACP request/notification exchange.
public struct McpRequestId: Hashable, Codable, Sendable {
    public let value: String

    public init(value: String) {
        self.value = value
    }

    public init(_ value: String) {
        self.value = value
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.value = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

extension McpRequestId: CustomStringConvertible {
    public var description: String { value }
}

extension McpRequestId: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.value = value
    }
}

/// **UNSTABLE** - Inner MCP JSON-RPC error carried in a `MessageMcpResponse`.
public struct McpError: Codable, Sendable, Hashable {
    /// JSON-RPC / MCP error code
    public let code: Int32

    /// Human-readable error message
    public let message: String

    /// Optional additional error data
    public let data: JsonValue?

    public init(
        code: Int32,
        message: String,
        data: JsonValue? = nil
    ) {
        self.code = code
        self.message = message
        self.data = data
    }
}

/// **UNSTABLE** - Request parameters for `mcp/message` (agent -> client).
///
/// Carries an inner MCP request to the client-provided MCP server identified by `serverId`.
public struct MessageMcpRequest: AcpRequest, Codable, Sendable, Hashable {
    /// Identifier of the target MCP server declared via `AcpMcpServer`
    public let serverId: McpServerAcpId

    /// Opaque request correlation identifier for the inner MCP request
    public let requestId: McpRequestId

    /// Inner MCP JSON-RPC method name (e.g., `"tools/list"`, `"tools/call"`)
    public let method: String

    /// Optional inner MCP params object
    public let params: [String: JsonValue]?

    /// Optional attributing session ID
    public let sessionId: SessionId?

    /// Optional attributing tool call ID (requires `sessionId` when set)
    public let toolCallId: ToolCallId?

    /// Optional outer ACP carrier metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        serverId: McpServerAcpId,
        requestId: McpRequestId,
        method: String,
        params: [String: JsonValue]? = nil,
        sessionId: SessionId? = nil,
        toolCallId: ToolCallId? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.serverId = serverId
        self.requestId = requestId
        self.method = method
        self.params = params
        self.sessionId = sessionId
        self.toolCallId = toolCallId
        self._meta = _meta
    }
}

/// **UNSTABLE** - Notification parameters for `mcp/message` (client -> agent).
///
/// Sent by the MCP provider to the consumer for an active request (e.g., progress or resource updates).
public struct MessageMcpNotification: AcpNotification, Codable, Sendable, Hashable {
    /// Identifier of the MCP server
    public let serverId: McpServerAcpId

    /// Correlation identifier of the active request
    public let requestId: McpRequestId

    /// Inner MCP notification method name
    public let method: String

    /// Optional inner MCP params object
    public let params: [String: JsonValue]?

    /// Optional outer ACP carrier metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        serverId: McpServerAcpId,
        requestId: McpRequestId,
        method: String,
        params: [String: JsonValue]? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.serverId = serverId
        self.requestId = requestId
        self.method = method
        self.params = params
        self._meta = _meta
    }
}

/// **UNSTABLE** - Response to an `mcp/message` request.
///
/// Carries exactly one inner MCP outcome: either an opaque `result` (which may be `.null`)
/// or an `McpError`.
public enum MessageMcpResponse: AcpResponse, Codable, Sendable, Hashable {
    case result(JsonValue, _meta: MetaField? = nil)
    case error(McpError, _meta: MetaField? = nil)

    public var _meta: MetaField? {
        switch self {
        case .result(_, let meta): return meta
        case .error(_, let meta): return meta
        }
    }

    private enum CodingKeys: String, CodingKey {
        case result
        case error
        case _meta // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)

        if container.contains(.result) {
            let value = try container.decode(JsonValue.self, forKey: .result)
            self = .result(value, _meta: meta)
        } else if container.contains(.error) {
            let err = try container.decode(McpError.self, forKey: .error)
            self = .error(err, _meta: meta)
        } else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "MessageMcpResponse must contain either 'result' or 'error'"
                )
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .result(let value, let meta):
            try container.encode(value, forKey: .result)
            try container.encodeIfPresent(meta, forKey: ._meta)
        case .error(let err, let meta):
            try container.encode(err, forKey: .error)
            try container.encodeIfPresent(meta, forKey: ._meta)
        }
    }
}
