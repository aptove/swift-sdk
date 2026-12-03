import Foundation

/// Notification that a new tool call has been initiated.
public struct ToolCallUpdate: Codable, Sendable, Hashable {
    public let toolCallId: ToolCallId
    public let title: String
    public let name: String?
    public let kind: ToolKind?
    public let status: ToolCallStatus?
    public let content: [ToolCallContent]
    public let locations: [ToolCallLocation]
    public let rawInput: JsonValue?
    public let rawOutput: JsonValue?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        toolCallId: ToolCallId,
        title: String,
        name: String? = nil,
        kind: ToolKind? = nil,
        status: ToolCallStatus? = nil,
        content: [ToolCallContent] = [],
        locations: [ToolCallLocation] = [],
        rawInput: JsonValue? = nil,
        rawOutput: JsonValue? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.toolCallId = toolCallId
        self.title = title
        self.name = name
        self.kind = kind
        self.status = status
        self.content = content
        self.locations = locations
        self.rawInput = rawInput
        self.rawOutput = rawOutput
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case toolCallId = "toolCallId"
        case title = "title"
        case name = "name"
        case kind = "kind"
        case status = "status"
        case content = "content"
        case locations = "locations"
        case rawInput = "rawInput"
        case rawOutput = "rawOutput"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        toolCallId = try container.decode(ToolCallId.self, forKey: .toolCallId)
        title = try container.decode(String.self, forKey: .title)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        kind = try container.decodeIfPresent(ToolKind.self, forKey: .kind)
        status = try container.decodeIfPresent(ToolCallStatus.self, forKey: .status)
        content = try container.decodeIfPresent([ToolCallContent].self, forKey: .content) ?? []
        locations = try container.decodeIfPresent([ToolCallLocation].self, forKey: .locations) ?? []
        rawInput = try container.decodeIfPresent(JsonValue.self, forKey: .rawInput)
        rawOutput = try container.decodeIfPresent(JsonValue.self, forKey: .rawOutput)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("tool_call", forKey: .sessionUpdate)
        try container.encode(toolCallId, forKey: .toolCallId)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(kind, forKey: .kind)
        try container.encodeIfPresent(status, forKey: .status)
        if !content.isEmpty {
            try container.encode(content, forKey: .content)
        }
        if !locations.isEmpty {
            try container.encode(locations, forKey: .locations)
        }
        try container.encodeIfPresent(rawInput, forKey: .rawInput)
        try container.encodeIfPresent(rawOutput, forKey: .rawOutput)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Update on the status or results of a tool call.
public struct ToolCallUpdateData: Codable, Sendable, Hashable {
    public let toolCallId: ToolCallId
    public let title: String?
    public let name: String?
    public let kind: ToolKind?
    public let status: ToolCallStatus?
    public let content: [ToolCallContent]?
    public let locations: [ToolCallLocation]?
    public let rawInput: JsonValue?
    public let rawOutput: JsonValue?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        toolCallId: ToolCallId,
        title: String? = nil,
        name: String? = nil,
        kind: ToolKind? = nil,
        status: ToolCallStatus? = nil,
        content: [ToolCallContent]? = nil,
        locations: [ToolCallLocation]? = nil,
        rawInput: JsonValue? = nil,
        rawOutput: JsonValue? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.toolCallId = toolCallId
        self.title = title
        self.name = name
        self.kind = kind
        self.status = status
        self.content = content
        self.locations = locations
        self.rawInput = rawInput
        self.rawOutput = rawOutput
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case toolCallId = "toolCallId"
        case title = "title"
        case name = "name"
        case kind = "kind"
        case status = "status"
        case content = "content"
        case locations = "locations"
        case rawInput = "rawInput"
        case rawOutput = "rawOutput"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        toolCallId = try container.decode(ToolCallId.self, forKey: .toolCallId)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        kind = try container.decodeIfPresent(ToolKind.self, forKey: .kind)
        status = try container.decodeIfPresent(ToolCallStatus.self, forKey: .status)
        content = try container.decodeIfPresent([ToolCallContent].self, forKey: .content)
        locations = try container.decodeIfPresent([ToolCallLocation].self, forKey: .locations)
        rawInput = try container.decodeIfPresent(JsonValue.self, forKey: .rawInput)
        rawOutput = try container.decodeIfPresent(JsonValue.self, forKey: .rawOutput)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("tool_call_update", forKey: .sessionUpdate)
        try container.encode(toolCallId, forKey: .toolCallId)
        try container.encodeIfPresent(title, forKey: .title)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(kind, forKey: .kind)
        try container.encodeIfPresent(status, forKey: .status)
        try container.encodeIfPresent(content, forKey: .content)
        try container.encodeIfPresent(locations, forKey: .locations)
        try container.encodeIfPresent(rawInput, forKey: .rawInput)
        try container.encodeIfPresent(rawOutput, forKey: .rawOutput)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// The agent's execution plan for complex tasks.
public struct PlanUpdate: Codable, Sendable, Hashable {
    public let entries: [PlanEntry]
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        entries: [PlanEntry],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.entries = entries
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case entries = "entries"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        entries = try container.decode([PlanEntry].self, forKey: .entries)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("plan", forKey: .sessionUpdate)
        try container.encode(entries, forKey: .entries)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Available commands are ready or have changed.
public struct AvailableCommandsUpdate: Codable, Sendable, Hashable {
    public let availableCommands: [AvailableCommand]
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        availableCommands: [AvailableCommand],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.availableCommands = availableCommands
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case availableCommands = "availableCommands"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        availableCommands = try container.decode([AvailableCommand].self, forKey: .availableCommands)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("available_commands_update", forKey: .sessionUpdate)
        try container.encode(availableCommands, forKey: .availableCommands)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// The current mode of the session has changed.
public struct CurrentModeUpdate: Codable, Sendable, Hashable {
    public let currentModeId: SessionModeId
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        currentModeId: SessionModeId,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.currentModeId = currentModeId
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case currentModeId = "currentModeId"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        currentModeId = try container.decode(SessionModeId.self, forKey: .currentModeId)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("current_mode_update", forKey: .sessionUpdate)
        try container.encode(currentModeId, forKey: .currentModeId)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Configuration options have been updated (unstable API).
public struct ConfigOptionUpdate: Codable, Sendable, Hashable {
    public let configOptions: [SessionConfigOption]
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        configOptions: [SessionConfigOption],
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.configOptions = configOptions
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case configOptions = "configOptions"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        configOptions = try container.decode([SessionConfigOption].self, forKey: .configOptions)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("config_option_update", forKey: .sessionUpdate)
        try container.encode(configOptions, forKey: .configOptions)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// **UNSTABLE** - Token usage update for the session.
public struct UsageUpdate: Codable, Sendable, Hashable {
    /// Number of tokens used
    public let used: Int64

    /// Total context size in tokens
    public let size: Int64

    /// Optional cost information
    public let cost: Cost?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        used: Int64,
        size: Int64,
        cost: Cost? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.used = used
        self.size = size
        self.cost = cost
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case used = "used"
        case size = "size"
        case cost = "cost"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        used = try container.decode(Int64.self, forKey: .used)
        size = try container.decode(Int64.self, forKey: .size)
        cost = try container.decodeIfPresent(Cost.self, forKey: .cost)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("usage_update", forKey: .sessionUpdate)
        try container.encode(used, forKey: .used)
        try container.encode(size, forKey: .size)
        try container.encodeIfPresent(cost, forKey: .cost)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// **UNSTABLE** - A plan update with richer format support and plan identity.
public struct PlanUpdateV2: Codable, Sendable, Hashable {
    public let plan: PlanVariant
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(plan: PlanVariant, _meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self.plan = plan
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case plan = "plan"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        plan = try container.decode(PlanVariant.self, forKey: .plan)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("plan_update", forKey: .sessionUpdate)
        try container.encode(plan, forKey: .plan)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Signals that a plan has been dismissed/removed.
public struct PlanRemovedUpdate: Codable, Sendable, Hashable {
    public let id: String
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Schema-aligned alias for `id`.
    public var planId: String { id }

    public init(id: String, _meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self.id = id
        self._meta = _meta
    }

    public init(planId: String, _meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self.id = planId
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case planId = "planId"
        case id = "id"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .planId)
            ?? container.decode(String.self, forKey: .id)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("plan_removed", forKey: .sessionUpdate)
        try container.encode(id, forKey: .planId)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Unknown session update for forward compatibility.
///
/// Captures any session update type not recognized by this SDK version along with its raw JSON payload.
public struct UnknownSessionUpdate: Sendable, Hashable {
    /// The raw session update type discriminator value
    public let sessionUpdateType: String

    /// The full raw JSON object for lossless round-tripping
    public let rawData: JsonValue?

    public init(sessionUpdateType: String, rawData: JsonValue? = nil) {
        self.sessionUpdateType = sessionUpdateType
        self.rawData = rawData
    }
}

/// Session information has been updated (unstable API).
public struct SessionInfoUpdate: Codable, Sendable, Hashable {
    public let title: String?
    public let updatedAt: String?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        title: String? = nil,
        updatedAt: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.title = title
        self.updatedAt = updatedAt
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case sessionUpdate = "sessionUpdate"
        case title = "title"
        case updatedAt = "updatedAt"
        case _meta = "_meta" // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
        _meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode("session_info_update", forKey: .sessionUpdate)
        try container.encodeIfPresent(title, forKey: .title)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}
