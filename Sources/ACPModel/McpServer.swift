import Foundation

/// An environment variable to set when launching an MCP server.
public struct EnvVariable: Codable, Sendable, Hashable {
    /// Variable name
    public let name: String

    /// Variable value
    public let value: String

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates an environment variable.
    public init(
        name: String,
        value: String,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.value = value
        self._meta = _meta
    }
}

/// An HTTP header to set when making requests to the MCP server.
public struct HttpHeader: Codable, Sendable, Hashable {
    /// Header name
    public let name: String

    /// Header value
    public let value: String

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates an HTTP header.
    public init(
        name: String,
        value: String,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.value = value
        self._meta = _meta
    }
}

/// **UNSTABLE** - Unique identifier for an MCP server using the ACP transport.
public struct McpServerAcpId: Hashable, Codable, Sendable {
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

extension McpServerAcpId: CustomStringConvertible {
    public var description: String { value }
}

extension McpServerAcpId: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.value = value
    }
}

/// Configuration for connecting to an MCP (Model Context Protocol) server.
///
/// MCP servers provide tools and context that the agent can use when
/// processing prompts.
///
/// See protocol docs: [MCP Servers](https://agentclientprotocol.com/protocol/session-setup#mcp-servers)
public enum McpServer: Codable, Sendable, Hashable {
    /// Stdio transport configuration (all agents MUST support this)
    case stdio(StdioMcpServer)

    /// HTTP transport configuration (requires mcp_capabilities.http)
    case http(HttpMcpServer)

    /// SSE transport configuration (requires mcp_capabilities.sse)
    case sse(SseMcpServer)

    /// **UNSTABLE** - ACP transport configuration (MCP-over-ACP, requires mcp_capabilities.acp)
    case acp(AcpMcpServer)

    // MARK: - Codable

    private enum CodingKeys: String, CodingKey {
        case type = "type"
        case name = "name"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let typeString = try container.decodeIfPresent(String.self, forKey: .type)

        switch typeString {
        case nil, "stdio":
            self = .stdio(try StdioMcpServer(from: decoder))
        case "http":
            self = .http(try HttpMcpServer(from: decoder))
        case "sse":
            self = .sse(try SseMcpServer(from: decoder))
        case "acp":
            self = .acp(try AcpMcpServer(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: container,
                debugDescription: "Unknown McpServer type: \(typeString ?? "nil")"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .stdio(let server):
            try server.encode(to: encoder)
        case .http(let server):
            try server.encode(to: encoder)
        case .sse(let server):
            try server.encode(to: encoder)
        case .acp(let server):
            try server.encode(to: encoder)
        }
    }
}

/// Stdio transport configuration for MCP servers.
public struct StdioMcpServer: Codable, Sendable, Hashable {
    /// Server name
    public let name: String

    /// Command to execute
    public let command: String

    /// Command arguments
    public let args: [String]

    /// Environment variables
    public let env: [EnvVariable]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates stdio MCP server configuration.
    public init(
        name: String,
        command: String,
        args: [String],
        env: [EnvVariable],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.command = command
        self.args = args
        self.env = env
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case name = "name"
        case command = "command"
        case args = "args"
        case env = "env"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        command = try container.decode(String.self, forKey: .command)
        args = try container.decodeIfPresent([String].self, forKey: .args) ?? []
        env = try container.decodeIfPresent([EnvVariable].self, forKey: .env) ?? []
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(command, forKey: .command)
        try container.encode(args, forKey: .args)
        try container.encode(env, forKey: .env)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// HTTP transport configuration for MCP servers.
public struct HttpMcpServer: Codable, Sendable, Hashable {
    /// Server name
    public let name: String

    /// Server URL
    public let url: String

    /// HTTP headers
    public let headers: [HttpHeader]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates HTTP MCP server configuration.
    public init(
        name: String,
        url: String,
        headers: [HttpHeader],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.url = url
        self.headers = headers
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case type = "type"
        case name = "name"
        case url = "url"
        case headers = "headers"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        url = try container.decode(String.self, forKey: .url)
        headers = try container.decode([HttpHeader].self, forKey: .headers)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("http", forKey: .type)
        try container.encode(name, forKey: .name)
        try container.encode(url, forKey: .url)
        try container.encode(headers, forKey: .headers)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// SSE transport configuration for MCP servers.
public struct SseMcpServer: Codable, Sendable, Hashable {
    /// Server name
    public let name: String

    /// Server URL
    public let url: String

    /// HTTP headers
    public let headers: [HttpHeader]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates SSE MCP server configuration.
    public init(
        name: String,
        url: String,
        headers: [HttpHeader],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.url = url
        self.headers = headers
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case type = "type"
        case name = "name"
        case url = "url"
        case headers = "headers"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        url = try container.decode(String.self, forKey: .url)
        headers = try container.decode([HttpHeader].self, forKey: .headers)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("sse", forKey: .type)
        try container.encode(name, forKey: .name)
        try container.encode(url, forKey: .url)
        try container.encode(headers, forKey: .headers)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// **UNSTABLE** - ACP transport configuration for MCP servers (MCP-over-ACP).
///
/// The MCP server is provided by an ACP component and communicates over the ACP channel
/// using `mcp/message`.
public struct AcpMcpServer: Codable, Sendable, Hashable {
    /// Server name
    public let name: String

    /// Unique opaque server identifier used to route `mcp/message` calls
    public let serverId: McpServerAcpId

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        name: String,
        serverId: McpServerAcpId,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.serverId = serverId
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case type = "type"
        case name = "name"
        case serverId = "serverId"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        serverId = try container.decode(McpServerAcpId.self, forKey: .serverId)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("acp", forKey: .type)
        try container.encode(name, forKey: .name)
        try container.encode(serverId, forKey: .serverId)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Schema-aligned typealias for ``AcpMcpServer``.
public typealias McpServerAcp = AcpMcpServer

/// A mode the agent can operate in.
///
/// See protocol docs: [Session Modes](https://agentclientprotocol.com/protocol/session-modes)
public struct SessionMode: Codable, Sendable, Hashable {
    /// Mode ID
    public let id: SessionModeId

    /// Human-readable mode name
    public let name: String

    /// Optional description
    public let description: String?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates a session mode.
    public init(
        id: SessionModeId,
        name: String,
        description: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.id = id
        self.name = name
        self.description = description
        self._meta = _meta
    }
}

/// The set of modes and the one currently active.
public struct SessionModeState: Codable, Sendable, Hashable {
    /// Currently active mode ID
    public let currentModeId: SessionModeId

    /// Available modes
    public let availableModes: [SessionMode]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session mode state.
    public init(
        currentModeId: SessionModeId,
        availableModes: [SessionMode],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.currentModeId = currentModeId
        self.availableModes = availableModes
        self._meta = _meta
    }
}

/// Information about a selectable model (unstable API).
public struct ModelInfo: Codable, Sendable, Hashable {
    /// Model ID
    public let modelId: ModelId

    /// Human-readable name
    public let name: String

    /// Optional description
    public let description: String?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates model info.
    public init(
        modelId: ModelId,
        name: String,
        description: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.modelId = modelId
        self.name = name
        self.description = description
        self._meta = _meta
    }
}

/// The set of models and the one currently active (unstable API).
public struct SessionModelState: Codable, Sendable, Hashable {
    /// Currently active model ID
    public let currentModelId: ModelId

    /// Available models
    public let availableModels: [ModelInfo]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session model state.
    public init(
        currentModelId: ModelId,
        availableModels: [ModelInfo],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.currentModelId = currentModelId
        self.availableModels = availableModels
        self._meta = _meta
    }
}
