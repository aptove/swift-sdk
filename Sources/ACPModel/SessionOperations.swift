// SPDX-License-Identifier: Apache-2.0
// Copyright 2025 Anthropic, PBC

// MARK: - Session Archive Filter & Session Status

/// **UNSTABLE** - Filter controlling whether archived sessions are returned by `session/list`.
public struct SessionArchiveFilter: Codable, Sendable, Hashable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let exclude = SessionArchiveFilter(rawValue: "exclude")
    public static let include = SessionArchiveFilter(rawValue: "include")
    public static let only = SessionArchiveFilter(rawValue: "only")

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension SessionArchiveFilter: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.rawValue = value
    }
}

extension SessionArchiveFilter: CustomStringConvertible {
    public var description: String { rawValue }
}

/// **UNSTABLE** - Lifecycle status of a session returned by `session/status`.
public struct SessionStatus: Codable, Sendable, Hashable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let open = SessionStatus(rawValue: "open")
    public static let saved = SessionStatus(rawValue: "saved")

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension SessionStatus: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.rawValue = value
    }
}

extension SessionStatus: CustomStringConvertible {
    public var description: String { rawValue }
}

// MARK: - List Sessions

/// Request parameters for listing existing sessions.
///
/// Only available if the Agent supports the `session.list` capability.
@available(*, message: "Unstable API - may change without notice")
public struct ListSessionsRequest: Codable, Sendable, Hashable {
    /// Opaque cursor token from a previous response's nextCursor field.
    public let cursor: Cursor?

    /// Optional filter to list sessions from a specific working directory.
    public let cwd: String?

    /// Optional filter to list sessions containing specific additional directories.
    public let additionalDirectories: [String]?

    /// **UNSTABLE** - Optional filter for archived sessions (`exclude`, `include`, `only`).
    public let archived: SessionArchiveFilter?

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a list sessions request.
    public init(
        cursor: Cursor? = nil,
        cwd: String? = nil,
        additionalDirectories: [String]? = nil,
        archived: SessionArchiveFilter? = nil,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.cursor = cursor
        self.cwd = cwd
        self.additionalDirectories = additionalDirectories
        self.archived = archived
        self._meta = _meta
    }
}

/// Response from listing sessions.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
///
/// ## Example
/// ```swift
/// let response = try await client.listSessions()
/// for session in response.sessions {
///     print("Session: \(session.sessionId)")
/// }
/// if let next = response.nextCursor {
///     // Fetch next page
/// }
/// ```
@available(*, message: "Unstable API - may change without notice")
public struct ListSessionsResponse: Codable, Sendable, Hashable {
    /// Array of session information objects.
    public let sessions: [SessionInfo]

    /// Opaque cursor token for fetching the next page.
    /// If nil, there are no more results.
    public let nextCursor: Cursor?

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a list sessions response.
    ///
    /// - Parameters:
    ///   - sessions: Array of session information objects
    ///   - nextCursor: Optional cursor for next page
    ///   - _meta: Optional metadata for protocol extensibility
    public init(
        sessions: [SessionInfo],
        nextCursor: Cursor? = nil,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessions = sessions
        self.nextCursor = nextCursor
        self._meta = _meta
    }
}

// MARK: - Fork Session

/// Request parameters for forking an existing session.
///
/// Creates a new session based on the context of an existing one, allowing
/// operations like generating summaries without affecting the original session's history.
///
/// Only available if the Agent supports the `session.fork` capability.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
///
/// ## Example
/// ```swift
/// let request = ForkSessionRequest(
///     sessionId: "original-session-id",
///     cwd: "/home/user/project"
/// )
/// ```
@available(*, message: "Unstable API - may change without notice")
public struct ForkSessionRequest: Codable, Sendable, Hashable {
    /// The ID of the session to fork.
    public let sessionId: SessionId

    /// **UNSTABLE** - Optional cursor ID specifying the point in history to fork from.
    public let cursorId: CursorId?

    /// The working directory for the new forked session.
    public let cwd: String

    /// List of MCP servers to connect to for this session.
    public let mcpServers: [McpServer]?

    /// Additional directories to include in the session context.
    public let additionalDirectories: [String]?

    /// Optional system prompt configuration.
    public let systemPrompt: SystemPrompt?

    /// **UNSTABLE** - Optional initial session configuration option values.
    public let configOptions: [InitialSessionConfigOption]?

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a fork session request.
    public init(
        sessionId: SessionId,
        cursorId: CursorId? = nil,
        cwd: String,
        mcpServers: [McpServer]? = nil,
        additionalDirectories: [String]? = nil,
        systemPrompt: SystemPrompt? = nil,
        configOptions: [InitialSessionConfigOption]? = nil,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self.cursorId = cursorId
        self.cwd = cwd
        self.mcpServers = mcpServers
        self.additionalDirectories = additionalDirectories
        self.systemPrompt = systemPrompt
        self.configOptions = configOptions
        self._meta = _meta
    }
}

/// Response from forking a session.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
@available(*, message: "Unstable API - may change without notice")
public struct ForkSessionResponse: Codable, Sendable, Hashable {
    /// Unique identifier for the newly created forked session.
    public let sessionId: SessionId

    /// Initial session configuration options if supported by the Agent.
    public let configOptions: [SessionConfigOption]?

    /// Initial model state if supported by the Agent.
    public let models: SessionModelState?

    /// Initial mode state if supported by the Agent.
    public let modes: SessionModeState?

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a fork session response.
    ///
    /// - Parameters:
    ///   - sessionId: The ID of the newly forked session
    ///   - configOptions: Optional initial configuration options
    ///   - models: Optional initial model state
    ///   - modes: Optional initial mode state
    ///   - _meta: Optional metadata for protocol extensibility
    public init(
        sessionId: SessionId,
        configOptions: [SessionConfigOption]? = nil,
        models: SessionModelState? = nil,
        modes: SessionModeState? = nil,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self.configOptions = configOptions
        self.models = models
        self.modes = modes
        self._meta = _meta
    }
}

// MARK: - Resume Session

/// Request parameters for resuming an existing session.
///
/// Resumes an existing session without returning previous messages (unlike `session/load`).
/// This is useful for agents that can resume sessions but don't implement full session loading.
///
/// Only available if the Agent supports the `session.resume` capability.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
///
/// ## Example
/// ```swift
/// let request = ResumeSessionRequest(
///     sessionId: "existing-session-id",
///     cwd: "/home/user/project"
/// )
/// ```
@available(*, message: "Unstable API - may change without notice")
public struct ResumeSessionRequest: Codable, Sendable, Hashable {
    /// The ID of the session to resume.
    public let sessionId: SessionId

    /// The working directory for this session.
    public let cwd: String

    /// List of MCP servers to connect to for this session.
    public let mcpServers: [McpServer]?

    /// Additional directories to include in the session context.
    public let additionalDirectories: [String]?

    /// Optional system prompt configuration.
    public let systemPrompt: SystemPrompt?

    /// **UNSTABLE** - Optional initial session configuration option values.
    public let configOptions: [InitialSessionConfigOption]?

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a resume session request.
    public init(
        sessionId: SessionId,
        cwd: String,
        mcpServers: [McpServer]? = nil,
        additionalDirectories: [String]? = nil,
        systemPrompt: SystemPrompt? = nil,
        configOptions: [InitialSessionConfigOption]? = nil,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self.cwd = cwd
        self.mcpServers = mcpServers
        self.additionalDirectories = additionalDirectories
        self.systemPrompt = systemPrompt
        self.configOptions = configOptions
        self._meta = _meta
    }
}

/// Response from resuming a session.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
@available(*, message: "Unstable API - may change without notice")
public struct ResumeSessionResponse: Codable, Sendable, Hashable {
    /// Initial session configuration options if supported by the Agent.
    public let configOptions: [SessionConfigOption]?

    /// Initial model state if supported by the Agent.
    public let models: SessionModelState?

    /// Initial mode state if supported by the Agent.
    public let modes: SessionModeState?

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a resume session response.
    ///
    /// - Parameters:
    ///   - configOptions: Optional initial configuration options
    ///   - models: Optional initial model state
    ///   - modes: Optional initial mode state
    ///   - _meta: Optional metadata for protocol extensibility
    public init(
        configOptions: [SessionConfigOption]? = nil,
        models: SessionModelState? = nil,
        modes: SessionModeState? = nil,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.configOptions = configOptions
        self.models = models
        self.modes = modes
        self._meta = _meta
    }
}

// MARK: - Close Session

/// Request to close an existing session.
///
/// Only available if the Agent supports the `session.close` capability.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
@available(*, message: "Unstable API - may change without notice")
public struct CloseSessionRequest: Codable, Sendable, Hashable {
    /// The ID of the session to close.
    public let sessionId: SessionId

    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a close session request.
    ///
    /// - Parameters:
    ///   - sessionId: The ID of the session to close
    ///   - _meta: Optional metadata for protocol extensibility
    public init(
        sessionId: SessionId,
        _meta: JsonValue? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self._meta = _meta
    }
}

/// Response from closing a session.
///
/// - Note: This is an **UNSTABLE** API that may change without notice.
@available(*, message: "Unstable API - may change without notice")
public struct CloseSessionResponse: Codable, Sendable, Hashable {
    /// Optional metadata for protocol extensibility.
    public let _meta: JsonValue? // swiftlint:disable:this identifier_name

    /// Creates a close session response.
    ///
    /// - Parameter _meta: Optional metadata for protocol extensibility
    public init(_meta: JsonValue? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

// MARK: - Session Status (`session/status`)

/// **UNSTABLE** - Request parameters for querying a session's lifecycle status (`session/status`).
public struct SessionStatusRequest: AcpRequest, AcpWithSessionId, Codable, Sendable, Hashable {
    public let sessionId: SessionId
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        sessionId: SessionId,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self._meta = _meta
    }
}

/// **UNSTABLE** - Response from `session/status`.
public struct SessionStatusResponse: AcpResponse, Codable, Sendable, Hashable {
    public let status: SessionStatus
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        status: SessionStatus,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.status = status
        self._meta = _meta
    }
}

// MARK: - Session Options (`session/options`)

/// **UNSTABLE** - Request parameters for querying available modes and config options (`session/options`).
public struct SessionOptionsRequest: AcpRequest, Codable, Sendable, Hashable {
    /// Working directory to evaluate options for
    public let cwd: String

    /// Optional additional directories
    public let additionalDirectories: [String]?

    /// Optional existing session ID
    public let sessionId: SessionId?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        cwd: String,
        additionalDirectories: [String]? = nil,
        sessionId: SessionId? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.cwd = cwd
        self.additionalDirectories = additionalDirectories
        self.sessionId = sessionId
        self._meta = _meta
    }
}

/// **UNSTABLE** - Response from `session/options`.
public struct SessionOptionsResponse: AcpResponse, Codable, Sendable, Hashable {
    public let modes: SessionModeState?
    public let configOptions: [SessionConfigOption]?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        modes: SessionModeState? = nil,
        configOptions: [SessionConfigOption]? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.modes = modes
        self.configOptions = configOptions
        self._meta = _meta
    }
}

// MARK: - Set Session Title (`session/set_title`)

/// **UNSTABLE** - Request parameters for updating a session's title (`session/set_title`).
public struct SetSessionTitleRequest: AcpRequest, AcpWithSessionId, Codable, Sendable, Hashable {
    public let sessionId: SessionId
    public let title: String
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        sessionId: SessionId,
        title: String,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self.title = title
        self._meta = _meta
    }
}

/// **UNSTABLE** - Response from `session/set_title`.
public struct SetSessionTitleResponse: AcpResponse, Codable, Sendable, Hashable {
    public let title: String
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        title: String,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.title = title
        self._meta = _meta
    }
}

// MARK: - Archive / Unarchive Session (`session/archive`, `session/unarchive`)

/// **UNSTABLE** - Request parameters for archiving a session (`session/archive`).
public struct ArchiveSessionRequest: AcpRequest, AcpWithSessionId, Codable, Sendable, Hashable {
    public let sessionId: SessionId
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        sessionId: SessionId,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self._meta = _meta
    }
}

/// **UNSTABLE** - Response from `session/archive`.
public struct ArchiveSessionResponse: AcpResponse, Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Request parameters for unarchiving a session (`session/unarchive`).
public struct UnarchiveSessionRequest: AcpRequest, AcpWithSessionId, Codable, Sendable, Hashable {
    public let sessionId: SessionId
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        sessionId: SessionId,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.sessionId = sessionId
        self._meta = _meta
    }
}

/// **UNSTABLE** - Response from `session/unarchive`.
public struct UnarchiveSessionResponse: AcpResponse, Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}
