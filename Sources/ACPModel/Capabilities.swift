import Foundation

/// File system capabilities that a client may support.
///
/// See protocol docs: [FileSystem](https://agentclientprotocol.com/protocol/initialization#filesystem)
public struct FileSystemCapability: Codable, Sendable, Hashable {
    /// Whether the client supports reading text files
    public let readTextFile: Bool

    /// Whether the client supports writing text files
    public let writeTextFile: Bool

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates file system capabilities.
    ///
    /// - Parameters:
    ///   - readTextFile: Read text file support
    ///   - writeTextFile: Write text file support
    ///   - _meta: Optional metadata
    public init(
        readTextFile: Bool = false,
        writeTextFile: Bool = false,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.readTextFile = readTextFile
        self.writeTextFile = writeTextFile
        self._meta = _meta
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.readTextFile = try container.decodeIfPresent(Bool.self, forKey: .readTextFile) ?? false
        self.writeTextFile = try container.decodeIfPresent(Bool.self, forKey: .writeTextFile) ?? false
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    private enum CodingKeys: String, CodingKey {
        case readTextFile, writeTextFile, _meta
    }
}

/// Prompt capabilities supported by the agent in `session/prompt` requests.
///
/// Baseline agent functionality requires support for text and resource links in prompt requests.
/// Other variants must be explicitly opted in to.
///
/// See protocol docs: [Prompt Capabilities](https://agentclientprotocol.com/protocol/initialization#prompt-capabilities)
public struct PromptCapabilities: Codable, Sendable, Hashable {
    /// Whether the agent supports audio in prompts
    public let audio: Bool

    /// Whether the agent supports images in prompts
    public let image: Bool

    /// Whether the agent supports embedded context resources
    public let embeddedContext: Bool

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates prompt capabilities.
    ///
    /// - Parameters:
    ///   - audio: Audio support
    ///   - image: Image support
    ///   - embeddedContext: Embedded context support
    ///   - _meta: Optional metadata
    public init(
        audio: Bool = false,
        image: Bool = false,
        embeddedContext: Bool = false,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.audio = audio
        self.image = image
        self.embeddedContext = embeddedContext
        self._meta = _meta
    }

    // Custom decoder to provide defaults for missing fields
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.audio = try container.decodeIfPresent(Bool.self, forKey: .audio) ?? false
        self.image = try container.decodeIfPresent(Bool.self, forKey: .image) ?? false
        self.embeddedContext = try container.decodeIfPresent(Bool.self, forKey: .embeddedContext) ?? false
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    private enum CodingKeys: String, CodingKey {
        case audio, image, embeddedContext, _meta
    }
}

/// **UNSTABLE**
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
///
/// Plan capabilities supported by the client.
///
/// When present, signals that the client supports `plan_update` and `plan_removed`
/// session update types. When absent, the agent must fall back to the existing
/// `plan` session update type.
public struct PlanCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Authentication capabilities supported by the client.
///
/// Advertised during initialization to inform the agent which authentication
/// method types can be handled (e.g., terminal-based authentication).
public struct AuthCapabilities: Codable, Sendable, Hashable {
    /// Whether the client supports terminal-based authentication methods
    public let terminal: Bool

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        terminal: Bool = false,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.terminal = terminal
        self._meta = _meta
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.terminal = try container.decodeIfPresent(Bool.self, forKey: .terminal) ?? false
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    private enum CodingKeys: String, CodingKey {
        case terminal, _meta
    }
}

/// MCP capabilities supported by the agent.
public struct McpCapabilities: Codable, Sendable, Hashable {
    /// Whether HTTP MCP transport is supported
    public let http: Bool

    /// Whether SSE MCP transport is supported
    public let sse: Bool

    /// **UNSTABLE** - Whether ACP (MCP-over-ACP) transport is supported
    public let acp: Bool

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates MCP capabilities.
    public init(
        http: Bool = false,
        sse: Bool = false,
        acp: Bool = false,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.http = http
        self.sse = sse
        self.acp = acp
        self._meta = _meta
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.http = try container.decodeIfPresent(Bool.self, forKey: .http) ?? false
        self.sse = try container.decodeIfPresent(Bool.self, forKey: .sse) ?? false
        self.acp = try container.decodeIfPresent(Bool.self, forKey: .acp) ?? false
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    private enum CodingKeys: String, CodingKey {
        case http, sse, acp, _meta
    }
}

// MARK: - Client Sub-Capabilities (v1 & v1-unstable)

/// Capability advertising client support for context compaction session updates.
public struct CompactionCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Capability advertising client support for boolean session configuration options.
public struct BooleanConfigOptionCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Session configuration option capabilities supported by the client.
public struct SessionConfigOptionsCapabilities: Codable, Sendable, Hashable {
    public let boolean: BooleanConfigOptionCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        boolean: BooleanConfigOptionCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.boolean = boolean
        self._meta = _meta
    }
}

/// Capability advertising client support for `notice` session updates.
public struct NoticeCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising client support for image blocks in prompt suggestions.
public struct PromptSuggestionsImageCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising client support for audio blocks in prompt suggestions.
public struct PromptSuggestionsAudioCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising client support for embedded context blocks in prompt suggestions.
public struct PromptSuggestionsEmbeddedContextCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising client support for `prompt_suggestions_update`.
public struct PromptSuggestionsCapabilities: Codable, Sendable, Hashable {
    public let image: PromptSuggestionsImageCapabilities?
    public let audio: PromptSuggestionsAudioCapabilities?
    public let embeddedContext: PromptSuggestionsEmbeddedContextCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        image: PromptSuggestionsImageCapabilities? = nil,
        audio: PromptSuggestionsAudioCapabilities? = nil,
        embeddedContext: PromptSuggestionsEmbeddedContextCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.image = image
        self.audio = audio
        self.embeddedContext = embeddedContext
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising client support for `cursor_update`.
public struct SessionCursorsCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Session-related capabilities supported by the client (`clientCapabilities.session`).
public struct ClientSessionCapabilities: Codable, Sendable, Hashable {
    public let compaction: CompactionCapabilities?
    public let configOptions: SessionConfigOptionsCapabilities?
    public let notices: NoticeCapabilities?
    public let promptSuggestions: PromptSuggestionsCapabilities?
    public let cursors: SessionCursorsCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        compaction: CompactionCapabilities? = nil,
        configOptions: SessionConfigOptionsCapabilities? = nil,
        notices: NoticeCapabilities? = nil,
        promptSuggestions: PromptSuggestionsCapabilities? = nil,
        cursors: SessionCursorsCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.compaction = compaction
        self.configOptions = configOptions
        self.notices = notices
        self.promptSuggestions = promptSuggestions
        self.cursors = cursors
        self._meta = _meta
    }
}

/// Capability advertising client support for subagents (`subagent_update`, `session_message`, `session_message_chunk`).
public struct SubagentCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

// MARK: - Agent Session Sub-Capabilities (v1 & v1-unstable)

/// Capability advertising agent support for `systemPrompt.mode = "override"`.
public struct SessionSystemPromptOverrideCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// System prompt mode capabilities supported by the agent.
public struct SessionSystemPromptModeCapabilities: Codable, Sendable, Hashable {
    public let override: SessionSystemPromptOverrideCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        override: SessionSystemPromptOverrideCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.override = override
        self._meta = _meta
    }
}

/// System prompt capabilities supported by the agent (`sessionCapabilities.systemPrompt`).
public struct SessionSystemPromptCapabilities: Codable, Sendable, Hashable {
    public let mode: SessionSystemPromptModeCapabilities?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        mode: SessionSystemPromptModeCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.mode = mode
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising agent support for `session/archive` and `session/unarchive`.
public struct SessionArchiveCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising agent support for `session/status`.
public struct SessionStatusCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising agent support for `session/options`.
public struct SessionOptionsCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising agent support for `session/set_title`.
public struct SessionTitleCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE**: Capabilities for forking sessions.
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
public struct SessionForkCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session fork capabilities.
    ///
    /// - Parameter _meta: Optional metadata
    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE**: Capabilities for listing sessions.
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
public struct SessionListCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session list capabilities.
    ///
    /// - Parameter _meta: Optional metadata
    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE**: Capabilities for resuming sessions.
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
public struct SessionResumeCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session resume capabilities.
    ///
    /// - Parameter _meta: Optional metadata
    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Capabilities for deleting sessions from history.
///
/// By supplying `{}` it means that the agent supports the `session/delete` method.
public struct SessionDeleteCapabilities: Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE**: Capabilities for closing sessions.
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
public struct SessionCloseCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session close capabilities.
    ///
    /// - Parameter _meta: Optional metadata
    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE**: Capabilities for additional directories in sessions.
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
public struct SessionAdditionalDirectoriesCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session additional directories capabilities.
    ///
    /// - Parameter _meta: Optional metadata
    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Session capabilities supported by the agent.
public struct SessionCapabilities: Codable, Sendable, Hashable {
    /// Fork session capability (unstable)
    public let fork: SessionForkCapabilities?

    /// List sessions capability
    public let list: SessionListCapabilities?

    /// Resume session capability
    public let resume: SessionResumeCapabilities?

    /// Delete session capability
    public let delete: SessionDeleteCapabilities?

    /// Close session capability
    public let close: SessionCloseCapabilities?

    /// Additional directories capability
    public let additionalDirectories: SessionAdditionalDirectoriesCapabilities?

    /// System prompt capability
    public let systemPrompt: SessionSystemPromptCapabilities?

    /// **UNSTABLE** - Archive / unarchive session capability
    public let archive: SessionArchiveCapabilities?

    /// **UNSTABLE** - Session status query capability (`session/status`)
    public let status: SessionStatusCapabilities?

    /// **UNSTABLE** - Session options query capability (`session/options`)
    public let options: SessionOptionsCapabilities?

    /// **UNSTABLE** - Session title mutation capability (`session/set_title`)
    public let title: SessionTitleCapabilities?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates session capabilities.
    public init(
        fork: SessionForkCapabilities? = nil,
        list: SessionListCapabilities? = nil,
        resume: SessionResumeCapabilities? = nil,
        delete: SessionDeleteCapabilities? = nil,
        close: SessionCloseCapabilities? = nil,
        additionalDirectories: SessionAdditionalDirectoriesCapabilities? = nil,
        systemPrompt: SessionSystemPromptCapabilities? = nil,
        archive: SessionArchiveCapabilities? = nil,
        status: SessionStatusCapabilities? = nil,
        options: SessionOptionsCapabilities? = nil,
        title: SessionTitleCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.fork = fork
        self.list = list
        self.resume = resume
        self.delete = delete
        self.close = close
        self.additionalDirectories = additionalDirectories
        self.systemPrompt = systemPrompt
        self.archive = archive
        self.status = status
        self.options = options
        self.title = title
        self._meta = _meta
    }
}

/// Capabilities supported by the client.
///
/// Advertised during initialization to inform the agent about
/// available features and methods.
///
/// See protocol docs: [Client Capabilities](https://agentclientprotocol.com/protocol/initialization#client-capabilities)
public struct ClientCapabilities: Codable, Sendable, Hashable {
    /// File system capabilities
    public let fs: FileSystemCapability?

    /// Whether terminal operations are supported
    public let terminal: Bool

    /// Session-related client capabilities (compaction, configOptions, notices, promptSuggestions, cursors)
    public let session: ClientSessionCapabilities?

    /// Subagent capabilities (`subagent_update`, `session_message`, `session_message_chunk`)
    public let subagents: SubagentCapabilities?

    /// Plan capabilities (`plan_update`, `plan_removed`)
    public let plan: PlanCapabilities?

    /// Authentication capabilities
    public let auth: AuthCapabilities?

    /// Legacy alias for `plan` (kept for backward compatibility)
    public let planCapabilities: PlanCapabilities?

    /// **UNSTABLE** - NES (Next Edit Suggestions) capabilities
    public let nes: ClientNesCapabilities?

    /// **UNSTABLE** - Position encodings supported by the client
    public let positionEncodings: [NesPositionEncodingKind]?

    /// Elicitation capabilities
    public let elicitation: ElicitationCapabilities?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates client capabilities.
    public init(
        fs: FileSystemCapability? = nil,
        terminal: Bool = false,
        session: ClientSessionCapabilities? = nil,
        subagents: SubagentCapabilities? = nil,
        plan: PlanCapabilities? = nil,
        auth: AuthCapabilities? = nil,
        planCapabilities: PlanCapabilities? = nil,
        nes: ClientNesCapabilities? = nil,
        positionEncodings: [NesPositionEncodingKind]? = nil,
        elicitation: ElicitationCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.fs = fs
        self.terminal = terminal
        self.session = session
        self.subagents = subagents
        self.plan = plan ?? planCapabilities
        self.auth = auth
        self.planCapabilities = planCapabilities ?? plan
        self.nes = nes
        self.positionEncodings = positionEncodings
        self.elicitation = elicitation
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case fs, terminal, session, subagents, plan, auth, planCapabilities, nes, positionEncodings, elicitation, _meta
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.fs = try container.decodeIfPresent(FileSystemCapability.self, forKey: .fs)
        self.terminal = try container.decodeIfPresent(Bool.self, forKey: .terminal) ?? false
        self.session = try container.decodeIfPresent(ClientSessionCapabilities.self, forKey: .session)
        self.subagents = try container.decodeIfPresent(SubagentCapabilities.self, forKey: .subagents)
        let decodedPlan = try container.decodeIfPresent(PlanCapabilities.self, forKey: .plan)
            ?? container.decodeIfPresent(PlanCapabilities.self, forKey: .planCapabilities)
        self.plan = decodedPlan
        self.planCapabilities = decodedPlan
        self.auth = try container.decodeIfPresent(AuthCapabilities.self, forKey: .auth)
        self.nes = try container.decodeIfPresent(ClientNesCapabilities.self, forKey: .nes)
        self.positionEncodings = try container.decodeIfPresent([NesPositionEncodingKind].self, forKey: .positionEncodings)
        self.elicitation = try container.decodeIfPresent(ElicitationCapabilities.self, forKey: .elicitation)
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(fs, forKey: .fs)
        try container.encode(terminal, forKey: .terminal)
        try container.encodeIfPresent(session, forKey: .session)
        try container.encodeIfPresent(subagents, forKey: .subagents)
        try container.encodeIfPresent(plan ?? planCapabilities, forKey: .plan)
        try container.encodeIfPresent(auth, forKey: .auth)
        try container.encodeIfPresent(nes, forKey: .nes)
        try container.encodeIfPresent(positionEncodings, forKey: .positionEncodings)
        try container.encodeIfPresent(elicitation, forKey: .elicitation)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

/// Logout capabilities supported by the agent.
///
/// Supplying an instance means the agent supports the `logout` method.
public struct LogoutCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// **UNSTABLE** - Capability advertising agent support for `auth/status`.
public struct AuthStatusCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Authentication-related capabilities supported by the agent.
public struct AgentAuthCapabilities: Codable, Sendable, Hashable {
    /// Whether the agent supports the logout method
    public let logout: LogoutCapabilities?

    /// **UNSTABLE** - Convenience boolean reflecting whether `auth/status` is supported.
    public let status: Bool?

    /// **UNSTABLE** - Schema-aligned `auth/status` capability object (`{}`).
    public let statusCapabilities: AuthStatusCapabilities?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        logout: LogoutCapabilities? = nil,
        status: Bool? = nil,
        statusCapabilities: AuthStatusCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.logout = logout
        if let statusCapabilities {
            self.statusCapabilities = statusCapabilities
            self.status = status ?? true
        } else {
            self.status = status
            self.statusCapabilities = (status == true) ? AuthStatusCapabilities() : nil
        }
        self._meta = _meta
    }

    // Custom decoder: accepts both schema-compliant `status: {}` object and legacy `status: Bool`.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.logout = try container.decodeIfPresent(LogoutCapabilities.self, forKey: .logout)
        if container.contains(.status) {
            if (try? container.decodeNil(forKey: .status)) == true {
                self.status = nil
                self.statusCapabilities = nil
            } else if let boolVal = try? container.decode(Bool.self, forKey: .status) {
                self.status = boolVal
                self.statusCapabilities = boolVal ? AuthStatusCapabilities() : nil
            } else if let objVal = try? container.decode(AuthStatusCapabilities.self, forKey: .status) {
                self.status = true
                self.statusCapabilities = objVal
            } else {
                self.status = true
                self.statusCapabilities = AuthStatusCapabilities()
            }
        } else {
            self.status = nil
            self.statusCapabilities = nil
        }
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(logout, forKey: .logout)
        if let statusCapabilities {
            try container.encode(statusCapabilities, forKey: .status)
        } else if let status {
            if status {
                try container.encode(AuthStatusCapabilities(), forKey: .status)
            } else {
                try container.encode(false, forKey: .status)
            }
        }
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }

    private enum CodingKeys: String, CodingKey {
        case logout, status, _meta
    }
}

/// **UNSTABLE** - Provider configuration capabilities supported by the agent.
///
/// By supplying `{}` it means that the agent supports provider configuration methods.
public struct ProvidersCapabilities: Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

/// Capabilities supported by the agent.
///
/// Advertised during initialization to inform the client about
/// available features and content types.
///
/// See protocol docs: [Agent Capabilities](https://agentclientprotocol.com/protocol/initialization#agent-capabilities)
public struct AgentCapabilities: Codable, Sendable, Hashable {
    /// Whether the agent supports loading existing sessions
    public let loadSession: Bool

    /// Prompt content type capabilities
    public let promptCapabilities: PromptCapabilities

    /// MCP transport capabilities
    public let mcpCapabilities: McpCapabilities?

    /// Session management capabilities
    public let sessionCapabilities: SessionCapabilities?

    /// **UNSTABLE** - Authentication-related capabilities
    public let auth: AgentAuthCapabilities?

    /// **UNSTABLE** - NES (Next Edit Suggestions) capabilities
    public let nes: NesCapabilities?

    /// **UNSTABLE** - Position encoding preferred by the agent
    public let positionEncoding: NesPositionEncodingKind?

    /// **UNSTABLE** - Provider configuration capabilities
    public let providers: ProvidersCapabilities?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates agent capabilities.
    ///
    /// - Parameters:
    ///   - loadSession: Load session support
    ///   - promptCapabilities: Prompt capabilities
    ///   - mcpCapabilities: MCP capabilities
    ///   - sessionCapabilities: Session capabilities
    ///   - auth: Authentication capabilities (unstable)
    ///   - nes: NES capabilities (unstable)
    ///   - positionEncoding: Position encoding (unstable)
    ///   - providers: Provider configuration capabilities (unstable)
    ///   - _meta: Optional metadata
    public init(
        loadSession: Bool = false,
        promptCapabilities: PromptCapabilities = PromptCapabilities(),
        mcpCapabilities: McpCapabilities? = nil,
        sessionCapabilities: SessionCapabilities? = nil,
        auth: AgentAuthCapabilities? = nil,
        nes: NesCapabilities? = nil,
        positionEncoding: NesPositionEncodingKind? = nil,
        providers: ProvidersCapabilities? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.loadSession = loadSession
        self.promptCapabilities = promptCapabilities
        self.mcpCapabilities = mcpCapabilities
        self.sessionCapabilities = sessionCapabilities
        self.auth = auth
        self.nes = nes
        self.positionEncoding = positionEncoding
        self.providers = providers
        self._meta = _meta
    }

    // Custom decoder to provide defaults for missing fields (protocol compatibility)
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.loadSession = try container.decodeIfPresent(Bool.self, forKey: .loadSession) ?? false
        self.promptCapabilities = try container.decodeIfPresent(PromptCapabilities.self, forKey: .promptCapabilities) ?? PromptCapabilities()
        self.mcpCapabilities = try container.decodeIfPresent(McpCapabilities.self, forKey: .mcpCapabilities)
        self.sessionCapabilities = try container.decodeIfPresent(SessionCapabilities.self, forKey: .sessionCapabilities)
        self.auth = try container.decodeIfPresent(AgentAuthCapabilities.self, forKey: .auth)
        self.nes = try container.decodeIfPresent(NesCapabilities.self, forKey: .nes)
        self.positionEncoding = try container.decodeIfPresent(NesPositionEncodingKind.self, forKey: .positionEncoding)
        self.providers = try container.decodeIfPresent(ProvidersCapabilities.self, forKey: .providers)
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    private enum CodingKeys: String, CodingKey {
        case loadSession, promptCapabilities, mcpCapabilities, sessionCapabilities, auth, nes, positionEncoding, providers, _meta
    }
}
