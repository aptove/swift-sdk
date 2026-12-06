import Foundation

// MARK: - Auth Method Types

/// Known authentication method types
public enum AuthMethodType: String, Codable, Sendable {
    case agent
    case envVar = "env_var"
    case terminal
}

// MARK: - Auth Method

/// Describes an available authentication method.
///
/// Authentication methods can be in various formats:
/// - Dictionary format with type, id, name, description
/// - Legacy string format (for backward compatibility)
public enum AuthMethod: Codable, Sendable, Hashable {
    /// Agent-based authentication (default).
    /// Agent handles the auth itself.
    case agent(AgentAuthMethod)

    /// Environment variable-based authentication.
    /// A user can enter a key and a client will pass it to the agent as an env variable.
    case envVar(EnvVarAuthMethod)

    /// Terminal-based authentication.
    /// The client runs an interactive terminal for the user to login via a TUI.
    case terminal(TerminalAuthMethod)

    /// Unknown authentication method for forward compatibility.
    /// Captures any auth method type not recognized by this SDK version.
    case unknown(UnknownAuthMethod)

    /// Legacy string format for backward compatibility
    case legacy(String)

    // MARK: - Codable

    public init(from decoder: Decoder) throws {
        // Try to decode as a dictionary first
        if let container = try? decoder.container(keyedBy: AuthMethodCodingKeys.self) {
            let typeString = try? container.decode(String.self, forKey: .type)
            let type = typeString.flatMap { AuthMethodType(rawValue: $0) }

            switch type {
            case .agent:
                self = .agent(try AgentAuthMethod(from: decoder))
            case .none:
                if typeString != nil {
                    // Unrecognized type string — decode as unknown for forward compatibility
                    self = .unknown(try UnknownAuthMethod(from: decoder))
                } else {
                    // No type field at all — default to agent
                    self = .agent(try AgentAuthMethod(from: decoder))
                }
            case .envVar:
                self = .envVar(try EnvVarAuthMethod(from: decoder))
            case .terminal:
                self = .terminal(try TerminalAuthMethod(from: decoder))
            }
        } else {
            // Try to decode as a string (legacy format)
            let container = try decoder.singleValueContainer()
            let stringValue = try container.decode(String.self)
            self = .legacy(stringValue)
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .agent(let method):
            try method.encode(to: encoder)
        case .envVar(let method):
            try method.encode(to: encoder)
        case .terminal(let method):
            try method.encode(to: encoder)
        case .unknown(let method):
            try method.encode(to: encoder)
        case .legacy(let value):
            var container = encoder.singleValueContainer()
            try container.encode(value)
        }
    }

    private enum AuthMethodCodingKeys: String, CodingKey {
        case type
        case id
        case name
        case description
    }

    // MARK: - Convenience Properties

    /// The ID of the auth method
    public var id: AuthMethodId? {
        switch self {
        case .agent(let m): return m.id
        case .envVar(let m): return m.id
        case .terminal(let m): return m.id
        case .unknown(let m): return m.id
        case .legacy(let s): return AuthMethodId(value: s)
        }
    }

    /// The name of the auth method
    public var name: String? {
        switch self {
        case .agent(let m): return m.name
        case .envVar(let m): return m.name
        case .terminal(let m): return m.name
        case .unknown(let m): return m.name
        case .legacy(let s): return s
        }
    }
}

// MARK: - Agent Auth Method

/// Agent-based authentication method.
public struct AgentAuthMethod: Codable, Sendable, Hashable {
    public let id: AuthMethodId
    public let name: String
    public let description: String?
    public let type: String?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        id: AuthMethodId,
        name: String,
        description: String? = nil,
        type: String? = AuthMethodType.agent.rawValue,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self._meta = _meta
    }
}

// MARK: - Auth EnvVar

/// Describes a single environment variable required for authentication.
public struct AuthEnvVar: Codable, Sendable, Hashable {
    /// The environment variable name
    public let name: String

    /// Optional human-readable label
    public let label: String?

    /// Whether the value is a secret (should be masked in UI)
    public let secret: Bool

    /// Whether the variable is optional
    public let optional: Bool

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        name: String,
        label: String? = nil,
        secret: Bool = true,
        optional: Bool = false,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.name = name
        self.label = label
        self.secret = secret
        self.optional = optional
        self._meta = _meta
    }
}

// MARK: - EnvVar Auth Method

/// Environment variable-based authentication method.
public struct EnvVarAuthMethod: Codable, Sendable, Hashable {
    public let id: AuthMethodId
    public let name: String
    public let description: String?
    public let type: String
    public let vars: [AuthEnvVar]
    public let link: String?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        id: AuthMethodId,
        name: String,
        description: String? = nil,
        vars: [AuthEnvVar],
        link: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = AuthMethodType.envVar.rawValue
        self.vars = vars
        self.link = link
        self._meta = _meta
    }
}

// MARK: - Terminal Auth Method

/// Terminal-based authentication method.
public struct TerminalAuthMethod: Codable, Sendable, Hashable {
    public let id: AuthMethodId
    public let name: String
    public let description: String?
    public let type: String
    public let args: [String]?
    public let env: [String: String]?
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        id: AuthMethodId,
        name: String,
        description: String? = nil,
        args: [String]? = nil,
        env: [String: String]? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = AuthMethodType.terminal.rawValue
        self.args = args
        self.env = env
        self._meta = _meta
    }
}

// MARK: - Unknown Auth Method

/// Unknown authentication method for forward compatibility.
public struct UnknownAuthMethod: Codable, Sendable, Hashable {
    public let id: AuthMethodId
    public let name: String
    public let description: String?
    public let type: String
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        id: AuthMethodId,
        name: String,
        description: String? = nil,
        type: String,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self._meta = _meta
    }
}

// MARK: - Authenticate Request

/// Request to authenticate with the agent using a specific method.
///
/// Authentication allows clients to prove their identity to the agent
/// using various authentication methods.
public struct AuthenticateRequest: AcpRequest, Codable, Sendable, Hashable {
    /// The authentication method to use
    public let methodId: AuthMethodId

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates an authenticate request.
    ///
    /// - Parameters:
    ///   - methodId: The authentication method ID
    ///   - _meta: Optional metadata
    public init(
        methodId: AuthMethodId,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.methodId = methodId
        self._meta = _meta
    }
}

// MARK: - Authenticate Response

/// Response to an authentication request.
///
/// Indicates whether authentication was successful.
public struct AuthenticateResponse: AcpResponse, Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    /// Creates an authenticate response.
    ///
    /// - Parameter _meta: Optional metadata
    public init(
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self._meta = _meta
    }
}

// MARK: - Logout Request

/// **UNSTABLE**
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
///
/// Request parameters for the logout method.
///
/// Terminates the current authenticated session.
public struct LogoutRequest: AcpRequest, Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

// MARK: - Logout Response

/// **UNSTABLE**
///
/// This capability is not part of the spec yet, and may be removed or changed at any point.
///
/// Response to the `logout` method.
public struct LogoutResponse: AcpResponse, Codable, Sendable, Hashable {
    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

// MARK: - Auth State & Account (v1-unstable)

/// **UNSTABLE** - Authentication state reported by `auth/status` and `auth/status_update`.
///
/// Well-known states are provided as static constants; unknown string values are
/// preserved for forward compatibility.
public struct AuthState: Codable, Sendable, Hashable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let authenticated = AuthState(rawValue: "authenticated")
    public static let unauthenticated = AuthState(rawValue: "unauthenticated")
    public static let notRequired = AuthState(rawValue: "not_required")
    public static let unknown = AuthState(rawValue: "unknown")

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension AuthState: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.rawValue = value
    }
}

extension AuthState: CustomStringConvertible {
    public var description: String { rawValue }
}

/// **UNSTABLE** - Information about an authenticated account reported in `auth/status` or `auth/status_update`.
public struct AuthAccount: Codable, Sendable, Hashable {
    /// Human-readable account label
    public let label: String

    /// Optional longer description
    public let description: String?

    /// Whether this account is currently active
    public let active: Bool?

    /// Optional user display name
    public let name: String?

    /// Optional user email
    public let email: String?

    /// Optional organization name
    public let organization: String?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        label: String,
        description: String? = nil,
        active: Bool? = nil,
        name: String? = nil,
        email: String? = nil,
        organization: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.label = label
        self.description = description
        self.active = active
        self.name = name
        self.email = email
        self.organization = organization
        self._meta = _meta
    }
}

// MARK: - Auth Status Request

/// **UNSTABLE** - Request parameters for the `auth/status` method.
public struct AuthStatusRequest: AcpRequest, Codable, Sendable, Hashable {
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(_meta: MetaField? = nil) { // swiftlint:disable:this identifier_name
        self._meta = _meta
    }
}

// MARK: - Auth Status Response

/// **UNSTABLE** - Response to the `auth/status` method.
///
/// Conforms to the ACP v1-unstable `AuthStatusResponse` wire format (`state`, `accounts`, `_meta`),
/// while preserving backward-compatible decoding of legacy `{authenticated, message}` payloads
/// and convenience accessors.
public struct AuthStatusResponse: AcpResponse, Codable, Sendable, Hashable {
    /// Current authentication state
    public let state: AuthState

    /// Configured accounts, if available
    public let accounts: [AuthAccount]?

    /// Convenience boolean indicating whether `state == .authenticated` (backward compatibility)
    public let authenticated: Bool

    /// Optional human-readable message (backward compatibility)
    public let message: String?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        state: AuthState,
        accounts: [AuthAccount]? = nil,
        message: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.state = state
        self.accounts = accounts
        self.authenticated = (state == .authenticated)
        self.message = message
        self._meta = _meta
    }

    public init(
        authenticated: Bool,
        message: String? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.authenticated = authenticated
        self.state = authenticated ? .authenticated : .unauthenticated
        self.accounts = nil
        self.message = message
        self._meta = _meta
    }

    private enum CodingKeys: String, CodingKey {
        case state
        case accounts
        case authenticated
        case message
        case _meta // swiftlint:disable:this identifier_name
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let decodedState = try container.decodeIfPresent(AuthState.self, forKey: .state) {
            self.state = decodedState
            self.authenticated = try container.decodeIfPresent(Bool.self, forKey: .authenticated)
                ?? (decodedState == .authenticated)
        } else {
            let legacyAuth = try container.decode(Bool.self, forKey: .authenticated)
            self.authenticated = legacyAuth
            self.state = legacyAuth ? .authenticated : .unauthenticated
        }
        self.accounts = try container.decodeIfPresent([AuthAccount].self, forKey: .accounts)
        self.message = try container.decodeIfPresent(String.self, forKey: .message)
        self._meta = try container.decodeIfPresent(MetaField.self, forKey: ._meta)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(state, forKey: .state)
        try container.encodeIfPresent(accounts, forKey: .accounts)
        try container.encodeIfPresent(message, forKey: .message)
        try container.encodeIfPresent(_meta, forKey: ._meta)
    }
}

// MARK: - Auth Status Update Notification

/// **UNSTABLE** - Notification sent by the agent when authentication status changes (`auth/status_update`).
public struct AuthStatusUpdateNotification: AcpNotification, Codable, Sendable, Hashable {
    /// Updated authentication state
    public let state: AuthState

    /// Updated accounts list, if available
    public let accounts: [AuthAccount]?

    /// Optional metadata
    public let _meta: MetaField? // swiftlint:disable:this identifier_name

    public init(
        state: AuthState,
        accounts: [AuthAccount]? = nil,
        _meta: MetaField? = nil // swiftlint:disable:this identifier_name
    ) {
        self.state = state
        self.accounts = accounts
        self._meta = _meta
    }
}

// MARK: - Auth Method ID

/// A unique identifier for an authentication method.
///
/// Authentication method IDs identify specific authentication
/// mechanisms supported by the agent.
public struct AuthMethodId: Hashable, Codable, Sendable {
    public let value: String

    /// Creates an auth method ID from a string value.
    ///
    /// - Parameter value: The auth method ID string
    public init(value: String) {
        self.value = value
    }

    // MARK: - Codable

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.value = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

// MARK: - CustomStringConvertible

extension AuthMethodId: CustomStringConvertible {
    public var description: String {
        value
    }
}

// MARK: - ExpressibleByStringLiteral

extension AuthMethodId: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.value = value
    }
}
