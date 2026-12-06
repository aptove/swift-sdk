import Foundation

// MARK: - Notice

/// Severity level for a `notice` session update.
///
/// Well-known severities are provided as constants; unknown string values are
/// preserved for forward compatibility.
public struct NoticeSeverity: Codable, Sendable, Hashable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let info = NoticeSeverity(rawValue: "info")
    public static let warning = NoticeSeverity(rawValue: "warning")
    public static let error = NoticeSeverity(rawValue: "error")

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension NoticeSeverity: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.rawValue = value
    }
}

extension NoticeSeverity: CustomStringConvertible {
    public var description: String { rawValue }
}

/// A short operational status message or alert sent as a `notice` session update.
public struct Notice: Codable, Sendable, Hashable {
    /// Severity level of the notice
    public let severity: NoticeSeverity

    /// Short human-readable title (non-empty)
    public let title: String

    /// Optional longer description
    public let description: String?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        severity: NoticeSeverity,
        title: String,
        description: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.severity = severity
        self.title = title
        self.description = description
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case severity = "severity"
        case title = "title"
        case description = "description"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        severity = try container.decode(NoticeSeverity.self, forKey: .severity)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("notice", forKey: .sessionUpdate)
        try container.encode(severity, forKey: .severity)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

// MARK: - Compaction

/// A unique identifier for a context compaction operation.
public struct CompactionId: Hashable, Codable, Sendable {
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

extension CompactionId: CustomStringConvertible {
    public var description: String { value }
}

extension CompactionId: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.value = value
    }
}

/// Lifecycle status for a context compaction operation.
public struct CompactionStatus: Codable, Sendable, Hashable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let inProgress = CompactionStatus(rawValue: "in_progress")
    public static let completed = CompactionStatus(rawValue: "completed")
    public static let failed = CompactionStatus(rawValue: "failed")
    public static let cancelled = CompactionStatus(rawValue: "cancelled")

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension CompactionStatus: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.rawValue = value
    }
}

extension CompactionStatus: CustomStringConvertible {
    public var description: String { rawValue }
}

/// Status update for a context compaction operation (`compaction_update`).
public struct CompactionUpdate: Codable, Sendable, Hashable {
    /// Identifier of the compaction operation
    public let compactionId: CompactionId

    /// Current status of compaction
    public let status: CompactionStatus

    /// Optional final summary content blocks (when completed)
    public let summary: [ContentBlock]?

    /// Optional error message (when failed)
    public let error: String?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        compactionId: CompactionId,
        status: CompactionStatus,
        summary: [ContentBlock]? = nil,
        error: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.compactionId = compactionId
        self.status = status
        self.summary = summary
        self.error = error
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case compactionId = "compactionId"
        case status = "status"
        case summary = "summary"
        case error = "error"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        compactionId = try container.decode(CompactionId.self, forKey: .compactionId)
        status = try container.decode(CompactionStatus.self, forKey: .status)
        summary = try container.decodeIfPresent([ContentBlock].self, forKey: .summary)
        error = try container.decodeIfPresent(String.self, forKey: .error)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("compaction_update", forKey: .sessionUpdate)
        try container.encode(compactionId, forKey: .compactionId)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(summary, forKey: .summary)
        try container.encodeIfPresent(error, forKey: .error)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Streamed chunk of a compaction summary (`compaction_summary_chunk`).
public struct CompactionSummaryChunk: Codable, Sendable, Hashable {
    /// Identifier of the compaction operation
    public let compactionId: CompactionId

    /// Streamed content block chunk
    public let content: ContentBlock

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        compactionId: CompactionId,
        content: ContentBlock,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.compactionId = compactionId
        self.content = content
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case compactionId = "compactionId"
        case content = "content"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        compactionId = try container.decode(CompactionId.self, forKey: .compactionId)
        content = try container.decode(ContentBlock.self, forKey: .content)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("compaction_summary_chunk", forKey: .sessionUpdate)
        try container.encode(compactionId, forKey: .compactionId)
        try container.encode(content, forKey: .content)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

// MARK: - Prompt Suggestions

/// **UNSTABLE** - A suggested follow-up user prompt.
public struct PromptSuggestion: Codable, Sendable, Hashable {
    /// Content blocks forming the suggested prompt
    public let prompt: [ContentBlock]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        prompt: [ContentBlock],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.prompt = prompt
        self._meta = _meta
    }
}

/// **UNSTABLE** - Suggested follow-up prompts update (`prompt_suggestions_update`).
public struct PromptSuggestionsUpdate: Codable, Sendable, Hashable {
    /// List of suggested follow-up prompts
    public let suggestions: [PromptSuggestion]

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        suggestions: [PromptSuggestion],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.suggestions = suggestions
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case suggestions = "suggestions"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        suggestions = try container.decode([PromptSuggestion].self, forKey: .suggestions)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("prompt_suggestions_update", forKey: .sessionUpdate)
        try container.encode(suggestions, forKey: .suggestions)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

// MARK: - Cursors

/// **UNSTABLE** - Opaque identifier for a session history cursor.
public struct CursorId: Hashable, Codable, Sendable {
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

extension CursorId: CustomStringConvertible {
    public var description: String { value }
}

extension CursorId: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.value = value
    }
}

/// **UNSTABLE** - Fork capability for a session cursor.
public struct CursorForkCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Operations supported at a specific session cursor.
public struct CursorCapabilities: Codable, Sendable, Hashable {
    public let fork: CursorForkCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        fork: CursorForkCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.fork = fork
        self._meta = _meta
    }
}

/// **UNSTABLE** - Position relative to an anchored history item.
public struct CursorAnchorPosition: Codable, Sendable, Hashable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let before = CursorAnchorPosition(rawValue: "before")
    public static let after = CursorAnchorPosition(rawValue: "after")

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension CursorAnchorPosition: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.rawValue = value
    }
}

extension CursorAnchorPosition: CustomStringConvertible {
    public var description: String { rawValue }
}

/// **UNSTABLE** - Cursor anchor referencing a message by `messageId`.
public struct CursorMessageAnchor: Codable, Sendable, Hashable {
    public let messageId: MessageId
    public let position: CursorAnchorPosition
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        messageId: MessageId,
        position: CursorAnchorPosition,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.messageId = messageId
        self.position = position
        self._meta = _meta
    }
}

/// **UNSTABLE** - Cursor anchor referencing a tool call by `toolCallId`.
public struct CursorToolCallAnchor: Codable, Sendable, Hashable {
    public let toolCallId: ToolCallId
    public let position: CursorAnchorPosition
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        toolCallId: ToolCallId,
        position: CursorAnchorPosition,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.toolCallId = toolCallId
        self.position = position
        self._meta = _meta
    }
}

/// **UNSTABLE** - Cursor anchor referencing a compaction event by `compactionId`.
public struct CursorCompactionAnchor: Codable, Sendable, Hashable {
    public let compactionId: CompactionId
    public let position: CursorAnchorPosition
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        compactionId: CompactionId,
        position: CursorAnchorPosition,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.compactionId = compactionId
        self.position = position
        self._meta = _meta
    }
}

/// **UNSTABLE** - Anchor point in session history for a cursor.
public enum CursorAnchor: Codable, Sendable, Hashable {
    case userMessage(CursorMessageAnchor)
    case agentMessage(CursorMessageAnchor)
    case agentThought(CursorMessageAnchor)
    case sessionMessage(CursorMessageAnchor)
    case toolCall(CursorToolCallAnchor)
    case compaction(CursorCompactionAnchor)
    case other(type: String, raw: JsonValue?)

    private enum CodingKeys: String, CodingKey {
        case type
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let typeStr = try container.decode(String.self, forKey: .type)
        switch typeStr {
        case "user_message":
            self = .userMessage(try CursorMessageAnchor(from: decoder))
        case "agent_message":
            self = .agentMessage(try CursorMessageAnchor(from: decoder))
        case "agent_thought":
            self = .agentThought(try CursorMessageAnchor(from: decoder))
        case "session_message":
            self = .sessionMessage(try CursorMessageAnchor(from: decoder))
        case "tool_call":
            self = .toolCall(try CursorToolCallAnchor(from: decoder))
        case "compaction":
            self = .compaction(try CursorCompactionAnchor(from: decoder))
        default:
            let raw = try? decoder.singleValueContainer().decode(JsonValue.self)
            self = .other(type: typeStr, raw: raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .userMessage(let anchor):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("user_message", forKey: .type)
            try anchor.encode(to: encoder)
        case .agentMessage(let anchor):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("agent_message", forKey: .type)
            try anchor.encode(to: encoder)
        case .agentThought(let anchor):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("agent_thought", forKey: .type)
            try anchor.encode(to: encoder)
        case .sessionMessage(let anchor):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("session_message", forKey: .type)
            try anchor.encode(to: encoder)
        case .toolCall(let anchor):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("tool_call", forKey: .type)
            try anchor.encode(to: encoder)
        case .compaction(let anchor):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("compaction", forKey: .type)
            try anchor.encode(to: encoder)
        case .other(let typeStr, let raw):
            if let raw {
                try raw.encode(to: encoder)
            } else {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(typeStr, forKey: .type)
            }
        }
    }
}

/// **UNSTABLE** - Cursor update reporting an addressable point in session history (`cursor_update`).
public struct CursorUpdate: Codable, Sendable, Hashable {
    public let cursorId: CursorId
    public let capabilities: CursorCapabilities?
    public let anchor: CursorAnchor?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        cursorId: CursorId,
        capabilities: CursorCapabilities? = nil,
        anchor: CursorAnchor? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.cursorId = cursorId
        self.capabilities = capabilities
        self.anchor = anchor
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case cursorId = "cursorId"
        case capabilities = "capabilities"
        case anchor = "anchor"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        cursorId = try container.decode(CursorId.self, forKey: .cursorId)
        capabilities = try container.decodeIfPresent(CursorCapabilities.self, forKey: .capabilities)
        anchor = try container.decodeIfPresent(CursorAnchor.self, forKey: .anchor)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("cursor_update", forKey: .sessionUpdate)
        try container.encode(cursorId, forKey: .cursorId)
        try container.encodeIfPresent(capabilities, forKey: .capabilities)
        try container.encodeIfPresent(anchor, forKey: .anchor)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

// MARK: - Subagents & State Updates

/// Capability indicating a subagent session can be cancelled via `session/cancel`.
public struct SessionCancelCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Client-initiated session mutations permitted on a subagent session.
public struct SubagentSessionCapabilities: Codable, Sendable, Hashable {
    public let cancel: SessionCancelCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        cancel: SessionCancelCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.cancel = cancel
        self._meta = _meta
    }
}

/// Payload for a `running` state snapshot.
public struct RunningStateUpdate: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Payload for a `requires_action` state snapshot.
public struct RequiresActionStateUpdate: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Payload for an `unknown` state snapshot.
public struct UnknownStateUpdate: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Stop reason reported in an `idle` state snapshot.
public enum IdleStopReason: Sendable, Hashable {
    case endTurn
    case maxTokens
    case maxTurnRequests
    case refusal
    case cancelled
    case error(JsonRpcError.ErrorInfo?)
    case other(String)
}

/// Payload for an `idle` state snapshot.
public struct IdleStateUpdate: Codable, Sendable, Hashable {
    /// Optional reason why the turn stopped
    public let stopReason: IdleStopReason?

    /// Optional token usage snapshot
    public let usage: Usage?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        stopReason: IdleStopReason? = nil,
        usage: Usage? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.stopReason = stopReason
        self.usage = usage
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case stopReason, error, usage, _meta
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        usage = try container.decodeIfPresent(Usage.self, forKey: .usage)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)

        if let reason = try container.decodeIfPresent(String.self, forKey: .stopReason) {
            switch reason {
            case "end_turn":
                stopReason = .endTurn
            case "max_tokens":
                stopReason = .maxTokens
            case "max_turn_requests":
                stopReason = .maxTurnRequests
            case "refusal":
                stopReason = .refusal
            case "cancelled":
                stopReason = .cancelled
            case "error":
                let err = try container.decodeIfPresent(JsonRpcError.ErrorInfo.self, forKey: .error)
                stopReason = .error(err)
            default:
                stopReason = .other(reason)
            }
        } else {
            stopReason = nil
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let stopReason {
            switch stopReason {
            case .endTurn:
                try container.encode("end_turn", forKey: .stopReason)
            case .maxTokens:
                try container.encode("max_tokens", forKey: .stopReason)
            case .maxTurnRequests:
                try container.encode("max_turn_requests", forKey: .stopReason)
            case .refusal:
                try container.encode("refusal", forKey: .stopReason)
            case .cancelled:
                try container.encode("cancelled", forKey: .stopReason)
            case .error(let err):
                try container.encode("error", forKey: .stopReason)
                try container.encodeIfPresent(err, forKey: .error)
            case .other(let raw):
                try container.encode(raw, forKey: .stopReason)
            }
        }
        try container.encodeIfPresent(usage, forKey: .usage)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Current state snapshot for a session (used in `subagent_update`).
public enum StateUpdate: Codable, Sendable, Hashable {
    case running(RunningStateUpdate)
    case idle(IdleStateUpdate)
    case requiresAction(RequiresActionStateUpdate)
    case unknown(UnknownStateUpdate)
    case other(state: String, raw: JsonValue?)

    private enum CodingKeys: String, CodingKey {
        case state
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let stateStr = try container.decode(String.self, forKey: .state)
        switch stateStr {
        case "running":
            self = .running(try RunningStateUpdate(from: decoder))
        case "idle":
            self = .idle(try IdleStateUpdate(from: decoder))
        case "requires_action":
            self = .requiresAction(try RequiresActionStateUpdate(from: decoder))
        case "unknown":
            self = .unknown(try UnknownStateUpdate(from: decoder))
        default:
            let raw = try? decoder.singleValueContainer().decode(JsonValue.self)
            self = .other(state: stateStr, raw: raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .running(let payload):
            try container.encode("running", forKey: .state)
            try payload.encode(to: encoder)
        case .idle(let payload):
            try container.encode("idle", forKey: .state)
            try payload.encode(to: encoder)
        case .requiresAction(let payload):
            try container.encode("requires_action", forKey: .state)
            try payload.encode(to: encoder)
        case .unknown(let payload):
            try container.encode("unknown", forKey: .state)
            try payload.encode(to: encoder)
        case .other(let stateStr, let raw):
            if let raw {
                var single = encoder.singleValueContainer()
                try single.encode(raw)
            } else {
                try container.encode(stateStr, forKey: .state)
            }
        }
    }
}

/// Notification that the enclosing parent session created or updated a child subagent session (`subagent_update`).
///
/// Patch semantics: omitted fields keep their previous values; explicit `null` clears them.
/// Fields explicitly cleared with `null` are recorded in `clearedFields`.
public struct SubagentUpdate: Codable, Sendable, Hashable {
    /// The opaque session ID identifying the child session
    public let sessionId: SessionId

    /// Human-readable display title for the child
    public let title: String?

    /// Human-readable description of the child's role or purpose
    public let description: String?

    /// Permitted client-initiated mutations on the child session
    public let capabilities: SubagentSessionCapabilities?

    /// Current state snapshot for the child session
    public let state: StateUpdate?

    /// The child's working directory (absolute path)
    public let cwd: String?

    /// Additional workspace roots for the child
    public let additionalDirectories: [String]?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Field names explicitly set to JSON `null` in patch payloads (e.g. `"title"`, `"state"`).
    public let clearedFields: Set<String>

    public init(
        sessionId: SessionId,
        title: String? = nil,
        description: String? = nil,
        capabilities: SubagentSessionCapabilities? = nil,
        state: StateUpdate? = nil,
        cwd: String? = nil,
        additionalDirectories: [String]? = nil,
        _meta: MetaField? = nil, // swiftlint:disable:this identifier_name
        clearedFields: Set<String> = []
    ) {
        self.sessionId = sessionId
        self.title = title
        self.description = description
        self.capabilities = capabilities
        self.state = state
        self.cwd = cwd
        self.additionalDirectories = additionalDirectories
        self._meta = _meta
        self.clearedFields = clearedFields
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case sessionId = "sessionId"
        case title = "title"
        case description = "description"
        case capabilities = "capabilities"
        case state = "state"
        case cwd = "cwd"
        case additionalDirectories = "additionalDirectories"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sessionId = try container.decode(SessionId.self, forKey: .sessionId)

        var cleared: Set<String> = []

        func decodePatch<T: Decodable>(_ type: T.Type, forKey key: CodingKeys) throws -> T? {
            guard container.contains(key) else { return nil }
            if (try? container.decodeNil(forKey: key)) == true {
                cleared.insert(key.rawValue)
                return nil
            }
            return try container.decodeIfPresent(type, forKey: key)
        }

        title = try decodePatch(String.self, forKey: .title)
        description = try decodePatch(String.self, forKey: .description)
        capabilities = try decodePatch(SubagentSessionCapabilities.self, forKey: .capabilities)
        state = try decodePatch(StateUpdate.self, forKey: .state)
        cwd = try decodePatch(String.self, forKey: .cwd)
        additionalDirectories = try decodePatch([String].self, forKey: .additionalDirectories)
        _meta = try decodePatch(MetaField.self, forKey: ._meta)
        clearedFields = cleared
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("subagent_update", forKey: .sessionUpdate)
        try container.encode(sessionId, forKey: .sessionId)

        func encodePatch<T: Encodable>(_ value: T?, forKey key: CodingKeys) throws {
            if let value {
                try container.encode(value, forKey: key)
            } else if clearedFields.contains(key.rawValue) {
                try container.encodeNil(forKey: key)
            }
        }

        try encodePatch(title, forKey: .title)
        try encodePatch(description, forKey: .description)
        try encodePatch(capabilities, forKey: .capabilities)
        try encodePatch(state, forKey: .state)
        try encodePatch(cwd, forKey: .cwd)
        try encodePatch(additionalDirectories, forKey: .additionalDirectories)
        try encodePatch(_meta, forKey: ._meta)
    }
}

// MARK: - Session Messages (Inter-Session Messaging)

/// Message exchanged between sessions (e.g., parent and subagent) (`session_message`).
public struct SessionMessage: Codable, Sendable, Hashable {
    /// Unique identifier for this message
    public let messageId: MessageId

    /// Session ID of the sender, if distinct from the enclosing session
    public let senderSessionId: SessionId?

    /// Session ID of the recipient, if distinct from the enclosing session
    public let recipientSessionId: SessionId?

    /// Correlated message ID in the sender's session
    public let senderMessageId: MessageId?

    /// Correlated message ID in the recipient's session
    public let recipientMessageId: MessageId?

    /// Content blocks of the message (optional when streamed via `session_message_chunk`)
    public let content: [ContentBlock]?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        messageId: MessageId,
        senderSessionId: SessionId? = nil,
        recipientSessionId: SessionId? = nil,
        senderMessageId: MessageId? = nil,
        recipientMessageId: MessageId? = nil,
        content: [ContentBlock]? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.messageId = messageId
        self.senderSessionId = senderSessionId
        self.recipientSessionId = recipientSessionId
        self.senderMessageId = senderMessageId
        self.recipientMessageId = recipientMessageId
        self.content = content
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case messageId = "messageId"
        case senderSessionId = "senderSessionId"
        case recipientSessionId = "recipientSessionId"
        case senderMessageId = "senderMessageId"
        case recipientMessageId = "recipientMessageId"
        case content = "content"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        messageId = try container.decode(MessageId.self, forKey: .messageId)
        senderSessionId = try container.decodeIfPresent(SessionId.self, forKey: .senderSessionId)
        recipientSessionId = try container.decodeIfPresent(SessionId.self, forKey: .recipientSessionId)
        senderMessageId = try container.decodeIfPresent(MessageId.self, forKey: .senderMessageId)
        recipientMessageId = try container.decodeIfPresent(MessageId.self, forKey: .recipientMessageId)
        content = try container.decodeIfPresent([ContentBlock].self, forKey: .content)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("session_message", forKey: .sessionUpdate)
        try container.encode(messageId, forKey: .messageId)
        try container.encodeIfPresent(senderSessionId, forKey: .senderSessionId)
        try container.encodeIfPresent(recipientSessionId, forKey: .recipientSessionId)
        try container.encodeIfPresent(senderMessageId, forKey: .senderMessageId)
        try container.encodeIfPresent(recipientMessageId, forKey: .recipientMessageId)
        try container.encodeIfPresent(content, forKey: .content)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Streamed content chunk belonging to a `SessionMessage` (`session_message_chunk`).
public struct SessionMessageChunk: Codable, Sendable, Hashable {
    /// Identifier of the `SessionMessage` this chunk belongs to
    public let messageId: MessageId

    /// Content block chunk
    public let content: ContentBlock

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        messageId: MessageId,
        content: ContentBlock,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.messageId = messageId
        self.content = content
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case messageId = "messageId"
        case content = "content"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        messageId = try container.decode(MessageId.self, forKey: .messageId)
        content = try container.decode(ContentBlock.self, forKey: .content)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("session_message_chunk", forKey: .sessionUpdate)
        try container.encode(messageId, forKey: .messageId)
        try container.encode(content, forKey: .content)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}
