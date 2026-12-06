# Swift SDK Guidelines

## Architecture

The Swift SDK has two layers:

1. **ACPModel** — Pure Codable data types (structs/enums) for every ACP v1 + v1-unstable wire format
2. **ACP** — Runtime layer: `Protocol` actor, `ClientConnection`, `AgentConnection`, transports (`StdioTransport`, `WebSocketTransport`)

### Model types are ahead of runtime wiring

The model layer (ACPModel) was ported version-by-version from the Kotlin SDK (v0.20 through v0.33), then extended with types from the TypeScript reference SDK (`@agentclientprotocol/sdk` v2.x). As a result, model types often exist before the corresponding runtime wiring (handler registration in `ClientConnection`/`AgentConnection`, convenience methods in `ProtocolExtensions`).

When adding a new ACP method:
1. Add Codable request/response types to `ACPModel`
2. Add the convenience method to `ProtocolExtensions.swift`
3. Register the handler in `ClientConnection` and/or `AgentConnection`
4. Add tests

Do not assume that because a model type exists, the method is fully wired end-to-end. Check `ClientConnection.registerRequestHandlers()` and `AgentConnection.registerRequestHandlers()`.

## Build & Test

```bash
swift build
swift test
```

## Dependencies

- `swift-log` (apple/swift-log) — logging
- `swift-collections` (apple/swift-collections) — ordered collections
