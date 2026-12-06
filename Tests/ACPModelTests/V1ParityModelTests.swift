import XCTest
@testable import ACPModel

/// Comprehensive JSON wire round-trip tests verifying ACP v1 + v1-unstable parity
/// with `@agentclientprotocol/sdk` v2.12.0 (`schema/v1/schema.unstable.json`).
internal final class V1ParityModelTests: XCTestCase {
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - Helpers

    private func encodeToDict<T: Encodable>(_ value: T) throws -> [String: Any] {
        let data = try encoder.encode(value)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    // MARK: - SessionUpdate Variants

    func testNoticeSessionUpdateWireRoundTrip() throws {
        let wire = """
        {
            "sessionUpdate": "notice",
            "severity": "warning",
            "title": "Rate limit approaching",
            "description": "80% of hourly quota used",
            "_meta": {"source": "quota-monitor"}
        }
        """
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(wire.utf8))
        guard case .notice(let notice) = decoded else {
            return XCTFail("Expected .notice, got \(decoded)")
        }
        XCTAssertEqual(notice.severity, .warning)
        XCTAssertEqual(notice.title, "Rate limit approaching")
        XCTAssertEqual(notice.description, "80% of hourly quota used")
        XCTAssertEqual(notice._meta?.additionalData["source"], .string("quota-monitor"))

        let dict = try encodeToDict(decoded)
        XCTAssertEqual(dict["sessionUpdate"] as? String, "notice")
        XCTAssertEqual(dict["severity"] as? String, "warning")
        XCTAssertEqual(dict["title"] as? String, "Rate limit approaching")
        XCTAssertEqual(dict["description"] as? String, "80% of hourly quota used")

        // Custom open severity
        let customWire = #"{"sessionUpdate":"notice","severity":"audit","title":"Logged"}"#
        let custom = try decoder.decode(SessionUpdate.self, from: Data(customWire.utf8))
        if case .notice(let n) = custom {
            XCTAssertEqual(n.severity.rawValue, "audit")
        } else {
            XCTFail("Expected .notice")
        }
    }

    func testCompactionUpdateAndSummaryChunkWireRoundTrip() throws {
        let updateWire = """
        {
            "sessionUpdate": "compaction_update",
            "compactionId": "cmp-1",
            "status": "completed",
            "summary": [{"type": "text", "text": "Summarized 40 turns"}],
            "_meta": {"tokensSaved": 12000}
        }
        """
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(updateWire.utf8))
        guard case .compactionUpdate(let update) = decoded else {
            return XCTFail("Expected .compactionUpdate")
        }
        XCTAssertEqual(update.compactionId, "cmp-1")
        XCTAssertEqual(update.status, .completed)
        XCTAssertEqual(update.summary?.count, 1)
        XCTAssertNil(update.error)

        let roundTripped = try decoder.decode(SessionUpdate.self, from: try encoder.encode(decoded))
        XCTAssertEqual(roundTripped, decoded)

        let failedWire = """
        {
            "sessionUpdate": "compaction_update",
            "compactionId": "cmp-2",
            "status": "failed",
            "error": "Context window overflow"
        }
        """
        let failed = try decoder.decode(SessionUpdate.self, from: Data(failedWire.utf8))
        guard case .compactionUpdate(let f) = failed else {
            return XCTFail("Expected failed compactionUpdate")
        }
        XCTAssertEqual(f.status, .failed)
        XCTAssertEqual(f.error, "Context window overflow")

        let chunkWire = """
        {
            "sessionUpdate": "compaction_summary_chunk",
            "compactionId": "cmp-1",
            "content": {"type": "text", "text": "Part 1..."}
        }
        """
        let chunk = try decoder.decode(SessionUpdate.self, from: Data(chunkWire.utf8))
        guard case .compactionSummaryChunk(let c) = chunk else {
            return XCTFail("Expected .compactionSummaryChunk")
        }
        XCTAssertEqual(c.compactionId, "cmp-1")
        let chunkDict = try encodeToDict(chunk)
        XCTAssertEqual(chunkDict["sessionUpdate"] as? String, "compaction_summary_chunk")
        XCTAssertEqual(chunkDict["compactionId"] as? String, "cmp-1")
    }

    func testPromptSuggestionsUpdateWireRoundTrip() throws {
        let wire = """
        {
            "sessionUpdate": "prompt_suggestions_update",
            "suggestions": [
                {"prompt": [{"type": "text", "text": "Run the test suite"}]},
                {"prompt": [{"type": "text", "text": "Explain the diff"}]}
            ]
        }
        """
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(wire.utf8))
        guard case .promptSuggestionsUpdate(let update) = decoded else {
            return XCTFail("Expected .promptSuggestionsUpdate")
        }
        XCTAssertEqual(update.suggestions.count, 2)
        let dict = try encodeToDict(decoded)
        XCTAssertEqual(dict["sessionUpdate"] as? String, "prompt_suggestions_update")
        let redecoded = try decoder.decode(SessionUpdate.self, from: try encoder.encode(decoded))
        XCTAssertEqual(redecoded, decoded)
    }

    func testCursorUpdateAndAnchorsWireRoundTrip() throws {
        let anchors: [(String, String)] = [
            ("user_message", #"{"type":"user_message","messageId":"m1","position":"before"}"#),
            ("agent_message", #"{"type":"agent_message","messageId":"m2","position":"after"}"#),
            ("agent_thought", #"{"type":"agent_thought","messageId":"m3","position":"after"}"#),
            ("session_message", #"{"type":"session_message","messageId":"m4","position":"before"}"#),
            ("tool_call", #"{"type":"tool_call","toolCallId":"tc1","position":"after"}"#),
            ("compaction", #"{"type":"compaction","compactionId":"cmp1","position":"after"}"#),
            ("future_anchor", #"{"type":"future_anchor","custom":true}"#)
        ]

        for (expectedType, anchorJson) in anchors {
            let wire = """
            {
                "sessionUpdate": "cursor_update",
                "cursorId": "cur-\(expectedType)",
                "capabilities": {"fork": {}},
                "anchor": \(anchorJson)
            }
            """
            let decoded = try decoder.decode(SessionUpdate.self, from: Data(wire.utf8))
            guard case .cursorUpdate(let cur) = decoded else {
                return XCTFail("Expected .cursorUpdate for \(expectedType)")
            }
            XCTAssertEqual(cur.cursorId.value, "cur-\(expectedType)")
            XCTAssertNotNil(cur.capabilities?.fork)

            let dict = try encodeToDict(decoded)
            XCTAssertEqual(dict["sessionUpdate"] as? String, "cursor_update")
            let anchorDict = try XCTUnwrap(dict["anchor"] as? [String: Any])
            XCTAssertEqual(anchorDict["type"] as? String, expectedType)

            let roundTripped = try decoder.decode(SessionUpdate.self, from: try encoder.encode(decoded))
            XCTAssertEqual(roundTripped, decoded)
        }
    }

    func testSubagentUpdateStatesAndNullPatchSemantics() throws {
        let announceWire = """
        {
            "sessionUpdate": "subagent_update",
            "sessionId": "child-1",
            "title": "Code Reviewer",
            "description": "Audits Swift concurrency",
            "capabilities": {"cancel": {}},
            "state": {
                "state": "idle",
                "stopReason": "error",
                "error": {"code": -32603, "message": "Timed out"},
                "usage": {"totalTokens": 150, "inputTokens": 100, "outputTokens": 50}
            },
            "cwd": "/repo/sub",
            "additionalDirectories": ["/repo/shared"]
        }
        """
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(announceWire.utf8))
        guard case .subagentUpdate(let sub) = decoded else {
            return XCTFail("Expected .subagentUpdate")
        }
        XCTAssertEqual(sub.sessionId, "child-1")
        XCTAssertEqual(sub.title, "Code Reviewer")
        XCTAssertEqual(sub.description, "Audits Swift concurrency")
        XCTAssertNotNil(sub.capabilities?.cancel)
        XCTAssertEqual(sub.cwd, "/repo/sub")
        XCTAssertEqual(sub.additionalDirectories, ["/repo/shared"])
        guard case .idle(let idle) = sub.state,
              case .error(let errInfo) = idle.stopReason else {
            return XCTFail("Expected idle error state")
        }
        XCTAssertEqual(errInfo?.code, -32603)
        XCTAssertEqual(errInfo?.message, "Timed out")
        XCTAssertEqual(idle.usage?.totalTokens, 150)

        let roundTripped = try decoder.decode(SessionUpdate.self, from: try encoder.encode(decoded))
        XCTAssertEqual(roundTripped, decoded)

        // Patch clearing fields explicitly with JSON null
        let clearPatchWire = """
        {
            "sessionUpdate": "subagent_update",
            "sessionId": "child-1",
            "title": null,
            "state": null,
            "capabilities": null
        }
        """
        let cleared = try decoder.decode(SessionUpdate.self, from: Data(clearPatchWire.utf8))
        guard case .subagentUpdate(let patch) = cleared else {
            return XCTFail("Expected .subagentUpdate patch")
        }
        XCTAssertNil(patch.title)
        XCTAssertNil(patch.state)
        XCTAssertNil(patch.capabilities)
        XCTAssertTrue(patch.clearedFields.contains("title"))
        XCTAssertTrue(patch.clearedFields.contains("state"))
        XCTAssertTrue(patch.clearedFields.contains("capabilities"))
        XCTAssertFalse(patch.clearedFields.contains("cwd"))

        let patchDict = try encodeToDict(cleared)
        XCTAssertTrue(patchDict["title"] is NSNull)
        XCTAssertTrue(patchDict["state"] is NSNull)
        XCTAssertNil(patchDict["cwd"])
    }

    func testSessionMessageAndChunkWireRoundTrip() throws {
        let msgWire = """
        {
            "sessionUpdate": "session_message",
            "messageId": "sm-1",
            "senderSessionId": "parent-1",
            "recipientSessionId": "child-1",
            "senderMessageId": "orig-1",
            "recipientMessageId": "recv-1",
            "content": [{"type": "text", "text": "Inspect module A"}]
        }
        """
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(msgWire.utf8))
        guard case .sessionMessage(let msg) = decoded else {
            return XCTFail("Expected .sessionMessage")
        }
        XCTAssertEqual(msg.messageId, "sm-1")
        XCTAssertEqual(msg.senderSessionId, "parent-1")
        XCTAssertEqual(msg.recipientSessionId, "child-1")
        XCTAssertEqual(msg.senderMessageId, "orig-1")
        XCTAssertEqual(msg.recipientMessageId, "recv-1")
        XCTAssertEqual(msg.content?.count, 1)
        XCTAssertEqual(try decoder.decode(SessionUpdate.self, from: try encoder.encode(decoded)), decoded)

        let chunkWire = """
        {
            "sessionUpdate": "session_message_chunk",
            "messageId": "sm-1",
            "content": {"type": "text", "text": "streaming..."}
        }
        """
        let chunkDecoded = try decoder.decode(SessionUpdate.self, from: Data(chunkWire.utf8))
        guard case .sessionMessageChunk(let chunk) = chunkDecoded else {
            return XCTFail("Expected .sessionMessageChunk")
        }
        XCTAssertEqual(chunk.messageId, "sm-1")
        XCTAssertEqual(try decoder.decode(SessionUpdate.self, from: try encoder.encode(chunkDecoded)), chunkDecoded)
    }

    func testPlanUpdateV1WireFormatAndLegacyIdCompat() throws {
        // v1 stable uses `planId` and optional `path` on markdown
        let itemsWire = """
        {
            "sessionUpdate": "plan_update",
            "plan": {
                "type": "items",
                "planId": "plan-1",
                "entries": [{"content": "Step 1", "priority": "high", "status": "in_progress"}]
            }
        }
        """
        let itemsDecoded = try decoder.decode(SessionUpdate.self, from: Data(itemsWire.utf8))
        guard case .planUpdateV2(let pu1) = itemsDecoded,
              case .items(let id1, let entries, _) = pu1.plan else {
            return XCTFail("Expected plan_update items")
        }
        XCTAssertEqual(id1, "plan-1")
        XCTAssertEqual(entries.count, 1)

        let itemsDict = try encodeToDict(itemsDecoded)
        let planDict = try XCTUnwrap(itemsDict["plan"] as? [String: Any])
        XCTAssertEqual(planDict["planId"] as? String, "plan-1")

        let mdWire = """
        {
            "sessionUpdate": "plan_update",
            "plan": {
                "type": "markdown",
                "planId": "plan-md",
                "content": "# Plan\\n- Done",
                "path": "/repo/PLAN.md"
            }
        }
        """
        let mdDecoded = try decoder.decode(SessionUpdate.self, from: Data(mdWire.utf8))
        guard case .planUpdateV2(let pu2) = mdDecoded,
              case .markdown(let mdId, let mdContent, let mdPath, _) = pu2.plan else {
            return XCTFail("Expected plan_update markdown")
        }
        XCTAssertEqual(mdId, "plan-md")
        XCTAssertEqual(mdContent, "# Plan\n- Done")
        XCTAssertEqual(mdPath, "/repo/PLAN.md")

        let removedWire = #"{"sessionUpdate":"plan_removed","planId":"plan-1"}"#
        let removed = try decoder.decode(SessionUpdate.self, from: Data(removedWire.utf8))
        guard case .planRemoved(let rem) = removed else {
            return XCTFail("Expected plan_removed")
        }
        XCTAssertEqual(rem.planId, "plan-1")
        let remDict = try encodeToDict(removed)
        XCTAssertEqual(remDict["planId"] as? String, "plan-1")

        // Backward compat with legacy `"id"` key
        let legacyRemoved = try decoder.decode(
            SessionUpdate.self,
            from: Data(#"{"sessionUpdate":"plan_removed","id":"legacy-plan"}"#.utf8)
        )
        if case .planRemoved(let r) = legacyRemoved {
            XCTAssertEqual(r.id, "legacy-plan")
        } else {
            XCTFail("Expected legacy plan_removed")
        }
    }

    func testToolCallNameAndSessionReferenceContent() throws {
        let tcWire = """
        {
            "sessionUpdate": "tool_call",
            "toolCallId": "tc-sub-1",
            "title": "Spawn subagent",
            "name": "spawn_agent",
            "kind": "other",
            "status": "in_progress",
            "content": [
                {"type": "session", "sessionId": "child-session-42"},
                {"type": "content", "content": {"type": "text", "text": "started"}, "_meta": {"k": "v"}}
            ]
        }
        """
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(tcWire.utf8))
        guard case .toolCall(let tc) = decoded else {
            return XCTFail("Expected .toolCall")
        }
        XCTAssertEqual(tc.name, "spawn_agent")
        XCTAssertEqual(tc.content.count, 2)
        if case .session(let ref) = tc.content[0] {
            XCTAssertEqual(ref.sessionId, "child-session-42")
        } else {
            XCTFail("Expected .session content")
        }
        if case .content(let cc) = tc.content[1] {
            XCTAssertEqual(cc._meta?.additionalData["k"], .string("v"))
        } else {
            XCTFail("Expected .content")
        }

        let roundTripped = try decoder.decode(SessionUpdate.self, from: try encoder.encode(decoded))
        XCTAssertEqual(roundTripped, decoded)

        let updWire = #"{"sessionUpdate":"tool_call_update","toolCallId":"tc-sub-1","name":"spawn_agent","status":"completed"}"#
        let updDecoded = try decoder.decode(SessionUpdate.self, from: Data(updWire.utf8))
        guard case .toolCallUpdate(let upd) = updDecoded else {
            return XCTFail("Expected .toolCallUpdate")
        }
        XCTAssertEqual(upd.name, "spawn_agent")
    }

    func testUnknownSessionUpdateLosslessRoundTrip() throws {
        let wire = #"{"sessionUpdate":"future_experimental_event","foo":"bar","count":3}"#
        let decoded = try decoder.decode(SessionUpdate.self, from: Data(wire.utf8))
        guard case .unknown(let unk) = decoded else {
            return XCTFail("Expected .unknown")
        }
        XCTAssertEqual(unk.sessionUpdateType, "future_experimental_event")
        let dict = try encodeToDict(decoded)
        XCTAssertEqual(dict["sessionUpdate"] as? String, "future_experimental_event")
        XCTAssertEqual(dict["foo"] as? String, "bar")
        XCTAssertEqual(dict["count"] as? Int, 3)
    }

    // MARK: - Session Lifecycle & Config Models

    func testSessionRequestExtensionsAndInitialConfigOptions() throws {
        let req = NewSessionRequest(
            cwd: "/workspace",
            mcpServers: [
                .stdio(StdioMcpServer(name: "fs", command: "npx", args: ["-y", "fs"], env: [])),
                .acp(AcpMcpServer(name: "in-process", serverId: "srv-1"))
            ],
            additionalDirectories: ["/extra"],
            systemPrompt: SystemPrompt(mode: .append, content: [.text(TextContent(text: "Be concise"))]),
            configOptions: [
                InitialSessionConfigOption(configId: "mode", value: .string("architect")),
                InitialSessionConfigOption(configId: "auto_approve", value: .bool(true))
            ]
        )
        let dict = try encodeToDict(req)
        let servers = try XCTUnwrap(dict["mcpServers"] as? [[String: Any]])
        // Stdio omits `"type"` per v1 spec; ACP has `"type": "acp"`
        XCTAssertNil(servers[0]["type"])
        XCTAssertEqual(servers[1]["type"] as? String, "acp")
        XCTAssertEqual(servers[1]["serverId"] as? String, "srv-1")

        let cfg = try XCTUnwrap(dict["configOptions"] as? [[String: Any]])
        XCTAssertNil(cfg[0]["type"])
        XCTAssertEqual(cfg[0]["value"] as? String, "architect")
        XCTAssertEqual(cfg[1]["type"] as? String, "boolean")
        XCTAssertEqual(cfg[1]["value"] as? Bool, true)

        let decoded = try decoder.decode(NewSessionRequest.self, from: try encoder.encode(req))
        XCTAssertEqual(decoded, req)

        // ForkSessionRequest with cursorId, systemPrompt, configOptions
        let forkReq = ForkSessionRequest(
            sessionId: "s-1",
            cursorId: "cur-9",
            cwd: "/workspace",
            systemPrompt: SystemPrompt(mode: .override, content: [.text(TextContent(text: "New prompt"))]),
            configOptions: [InitialSessionConfigOption(configId: "fast", value: .bool(false))]
        )
        let forkDecoded = try decoder.decode(ForkSessionRequest.self, from: try encoder.encode(forkReq))
        XCTAssertEqual(forkDecoded, forkReq)

        // ListSessionsRequest with archived filter & SessionInfo with archived
        let listReq = ListSessionsRequest(cwd: "/workspace", archived: .only)
        let listDecoded = try decoder.decode(ListSessionsRequest.self, from: try encoder.encode(listReq))
        XCTAssertEqual(listDecoded.archived, .only)

        let info = SessionInfo(sessionId: "s-2", cwd: "/workspace", archived: true)
        let infoDecoded = try decoder.decode(SessionInfo.self, from: try encoder.encode(info))
        XCTAssertEqual(infoDecoded.archived, true)
    }

    func testNewSessionLifecycleModelsWireRoundTrip() throws {
        let statusReq = SessionStatusRequest(sessionId: "s-1")
        XCTAssertEqual(try decoder.decode(SessionStatusRequest.self, from: try encoder.encode(statusReq)), statusReq)

        let statusResp = try decoder.decode(SessionStatusResponse.self, from: Data(#"{"status":"open"}"#.utf8))
        XCTAssertEqual(statusResp.status, .open)

        let optsReq = SessionOptionsRequest(cwd: "/repo", additionalDirectories: ["/lib"], sessionId: "s-1")
        XCTAssertEqual(try decoder.decode(SessionOptionsRequest.self, from: try encoder.encode(optsReq)), optsReq)

        let optsResp = SessionOptionsResponse(
            modes: SessionModeState(currentModeId: "code", availableModes: [SessionMode(id: "code", name: "Code")]),
            configOptions: [
                .boolean(SessionConfigOptionBoolean(
                    id: "fast",
                    name: "Fast Mode",
                    category: .speed,
                    currentValue: true
                ))
            ]
        )
        XCTAssertEqual(try decoder.decode(SessionOptionsResponse.self, from: try encoder.encode(optsResp)), optsResp)

        let titleReq = SetSessionTitleRequest(sessionId: "s-1", title: "Refactor auth")
        XCTAssertEqual(try decoder.decode(SetSessionTitleRequest.self, from: try encoder.encode(titleReq)), titleReq)

        let titleResp = SetSessionTitleResponse(title: "Refactor auth")
        XCTAssertEqual(try decoder.decode(SetSessionTitleResponse.self, from: try encoder.encode(titleResp)), titleResp)

        let archReq = ArchiveSessionRequest(sessionId: "s-1")
        XCTAssertEqual(try decoder.decode(ArchiveSessionRequest.self, from: try encoder.encode(archReq)), archReq)

        let unarchReq = UnarchiveSessionRequest(sessionId: "s-1")
        XCTAssertEqual(try decoder.decode(UnarchiveSessionRequest.self, from: try encoder.encode(unarchReq)), unarchReq)
    }

    // MARK: - Auth & Capabilities

    func testAuthStatusModernAndLegacyCompatibility() throws {
        let modernWire = """
        {
            "state": "authenticated",
            "accounts": [
                {
                    "label": "Work",
                    "description": "Enterprise account",
                    "active": true,
                    "name": "Ada",
                    "email": "ada@example.com",
                    "organization": "Acme"
                }
            ]
        }
        """
        let modern = try decoder.decode(AuthStatusResponse.self, from: Data(modernWire.utf8))
        XCTAssertEqual(modern.state, .authenticated)
        XCTAssertTrue(modern.authenticated)
        XCTAssertEqual(modern.accounts?.count, 1)
        XCTAssertEqual(modern.accounts?.first?.description, "Enterprise account")
        XCTAssertEqual(modern.accounts?.first?.organization, "Acme")

        let dict = try encodeToDict(modern)
        XCTAssertEqual(dict["state"] as? String, "authenticated")

        // Legacy `{authenticated, message}` decoding compatibility
        let legacyWire = #"{"authenticated":false,"message":"Login required"}"#
        let legacy = try decoder.decode(AuthStatusResponse.self, from: Data(legacyWire.utf8))
        XCTAssertEqual(legacy.state, .unauthenticated)
        XCTAssertFalse(legacy.authenticated)
        XCTAssertEqual(legacy.message, "Login required")

        // AuthStatusUpdateNotification
        let updateNotif = AuthStatusUpdateNotification(
            state: .notRequired,
            accounts: [AuthAccount(label: "Local")]
        )
        let decodedNotif = try decoder.decode(
            AuthStatusUpdateNotification.self,
            from: try encoder.encode(updateNotif)
        )
        XCTAssertEqual(decodedNotif, updateNotif)
    }

    // swiftlint:disable:next function_body_length
    func testClientAndAgentCapabilitiesFullParity() throws {
        let clientCaps = ClientCapabilities(
            fs: FileSystemCapability(readTextFile: true, writeTextFile: true),
            terminal: true,
            session: ClientSessionCapabilities(
                compaction: CompactionCapabilities(),
                configOptions: SessionConfigOptionsCapabilities(boolean: BooleanConfigOptionCapabilities()),
                notices: NoticeCapabilities(),
                promptSuggestions: PromptSuggestionsCapabilities(
                    image: PromptSuggestionsImageCapabilities(),
                    audio: PromptSuggestionsAudioCapabilities(),
                    embeddedContext: PromptSuggestionsEmbeddedContextCapabilities()
                ),
                cursors: SessionCursorsCapabilities()
            ),
            subagents: SubagentCapabilities(),
            plan: PlanCapabilities(),
            auth: AuthCapabilities(terminal: true),
            elicitation: ElicitationCapabilities(
                form: ElicitationFormCapabilities(),
                url: ElicitationUrlCapabilities()
            )
        )

        let dict = try encodeToDict(clientCaps)
        XCTAssertNotNil(dict["plan"])
        XCTAssertNil(dict["planCapabilities"])
        XCTAssertNotNil(dict["subagents"])
        XCTAssertNotNil(dict["session"])
        let authDict = try XCTUnwrap(dict["auth"] as? [String: Any])
        XCTAssertEqual(authDict["terminal"] as? Bool, true)

        let decodedClientCaps = try decoder.decode(ClientCapabilities.self, from: try encoder.encode(clientCaps))
        XCTAssertEqual(decodedClientCaps, clientCaps)

        // Omitted optional defaults on empty `{}`
        let emptyClientCaps = try decoder.decode(ClientCapabilities.self, from: Data("{}".utf8))
        XCTAssertFalse(emptyClientCaps.terminal)

        // AgentCapabilities with all v1 + v1-unstable sub-capabilities
        let agentCaps = AgentCapabilities(
            loadSession: true,
            promptCapabilities: PromptCapabilities(audio: true, image: true, embeddedContext: true),
            mcpCapabilities: McpCapabilities(http: true, sse: true, acp: true),
            sessionCapabilities: SessionCapabilities(
                fork: SessionForkCapabilities(),
                list: SessionListCapabilities(),
                resume: SessionResumeCapabilities(),
                delete: SessionDeleteCapabilities(),
                close: SessionCloseCapabilities(),
                additionalDirectories: SessionAdditionalDirectoriesCapabilities(),
                systemPrompt: SessionSystemPromptCapabilities(
                    mode: SessionSystemPromptModeCapabilities(override: SessionSystemPromptOverrideCapabilities())
                ),
                archive: SessionArchiveCapabilities(),
                status: SessionStatusCapabilities(),
                options: SessionOptionsCapabilities(),
                title: SessionTitleCapabilities()
            ),
            auth: AgentAuthCapabilities(
                logout: LogoutCapabilities(),
                statusCapabilities: AuthStatusCapabilities()
            ),
            providers: ProvidersCapabilities()
        )

        let agentDict = try encodeToDict(agentCaps)
        let mcpDict = try XCTUnwrap(agentDict["mcpCapabilities"] as? [String: Any])
        XCTAssertEqual(mcpDict["acp"] as? Bool, true)
        let agentAuthDict = try XCTUnwrap(agentDict["auth"] as? [String: Any])
        XCTAssertTrue(agentAuthDict["status"] is [String: Any])

        let decodedAgentCaps = try decoder.decode(AgentCapabilities.self, from: try encoder.encode(agentCaps))
        XCTAssertEqual(decodedAgentCaps, agentCaps)
    }

    // MARK: - MCP-over-ACP & Elicitation

    func testMcpServerVariantsAndMessagesWireRoundTrip() throws {
        // Stdio without "type" (exact v1 spec) and with "type": "stdio" (legacy)
        let untaggedStdio = try decoder.decode(
            McpServer.self,
            from: Data(#"{"name":"local","command":"node","args":["srv.js"],"env":[]}"#.utf8)
        )
        guard case .stdio(let s1) = untaggedStdio else { return XCTFail("Expected .stdio") }
        XCTAssertEqual(s1.name, "local")

        let taggedStdio = try decoder.decode(
            McpServer.self,
            from: Data(#"{"type":"stdio","name":"local","command":"node","args":["srv.js"],"env":[]}"#.utf8)
        )
        XCTAssertEqual(untaggedStdio, taggedStdio)

        // ACP MCP server
        let acpWire = #"{"type":"acp","name":"ide-tools","serverId":"mcp-acp-1"}"#
        let acpServer = try decoder.decode(McpServer.self, from: Data(acpWire.utf8))
        guard case .acp(let acp) = acpServer else { return XCTFail("Expected .acp") }
        XCTAssertEqual(acp.serverId, "mcp-acp-1")

        // MessageMcpRequest / Notification / Response (result, null result, error)
        let mcpReq = MessageMcpRequest(
            serverId: "mcp-acp-1",
            requestId: "req-1",
            method: "tools/call",
            params: ["name": .string("lookup")],
            sessionId: "sess-1",
            toolCallId: "tc-1"
        )
        XCTAssertEqual(try decoder.decode(MessageMcpRequest.self, from: try encoder.encode(mcpReq)), mcpReq)

        let mcpNotif = MessageMcpNotification(
            serverId: "mcp-acp-1",
            requestId: "req-1",
            method: "notifications/progress",
            params: ["progress": .int(50)]
        )
        XCTAssertEqual(try decoder.decode(MessageMcpNotification.self, from: try encoder.encode(mcpNotif)), mcpNotif)

        let okResp = MessageMcpResponse.result(.object(["tools": .array([])]))
        let okDict = try encodeToDict(okResp)
        XCTAssertNotNil(okDict["result"])
        XCTAssertEqual(try decoder.decode(MessageMcpResponse.self, from: try encoder.encode(okResp)), okResp)

        let nullResp = MessageMcpResponse.result(.null)
        let nullDict = try encodeToDict(nullResp)
        XCTAssertTrue(nullDict["result"] is NSNull)
        XCTAssertEqual(try decoder.decode(MessageMcpResponse.self, from: try encoder.encode(nullResp)), nullResp)

        let errResp = MessageMcpResponse.error(McpError(code: -32601, message: "Tool not found"))
        let errDict = try encodeToDict(errResp)
        XCTAssertNotNil(errDict["error"])
        XCTAssertEqual(try decoder.decode(MessageMcpResponse.self, from: try encoder.encode(errResp)), errResp)
    }

    func testElicitationWireFormatParity() throws {
        let req = CreateElicitationRequest(
            scope: .session(sessionId: "sess-1", toolCallId: "tc-9"),
            mode: .form(requestedSchema: ElicitationSchema(
                title: "Confirm deployment",
                properties: [
                    "targets": .array(MultiSelectPropertySchema(
                        items: .untitled(UntitledMultiSelectItems(values: ["staging", "prod"]))
                    ))
                ],
                required: ["targets"],
                _meta: MetaField(additionalData: ["ui": .string("modal")])
            )),
            message: "Choose environments"
        )
        let dict = try encodeToDict(req)
        XCTAssertEqual(dict["sessionId"] as? String, "sess-1")
        XCTAssertEqual(dict["mode"] as? String, "form")
        let schemaDict = try XCTUnwrap(dict["requestedSchema"] as? [String: Any])
        let props = try XCTUnwrap(schemaDict["properties"] as? [String: Any])
        let targets = try XCTUnwrap(props["targets"] as? [String: Any])
        let items = try XCTUnwrap(targets["items"] as? [String: Any])
        XCTAssertEqual(items["type"] as? String, "string")

        let decodedReq = try decoder.decode(CreateElicitationRequest.self, from: try encoder.encode(req))
        XCTAssertEqual(decodedReq, req)

        // Open ElicitationAction fallback
        let futureAction = try decoder.decode(
            CreateElicitationResponse.self,
            from: Data(#"{"action":"defer"}"#.utf8)
        )
        XCTAssertEqual(futureAction.action, .other("defer"))
    }
}
