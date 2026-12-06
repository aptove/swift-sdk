import XCTest
@testable import ACP
@testable import ACPModel
import Foundation

private actor EventBox<T: Sendable> {
    private var items: [T] = []

    func append(_ item: T) {
        items.append(item)
    }

    func snapshot() -> [T] {
        items
    }
}

/// Connected ClientConnection <-> AgentConnection tests covering all new ACP v1 + v1-unstable methods
/// and bidirectional handlers over real `StdioTransport` pipes.
internal final class V1ParityConnectionTests: XCTestCase {

    private final class FullParityAgent: Agent, @unchecked Sendable {
        let cancels = EventBox<CancelNotification>()
        let cancelRequests = EventBox<CancelRequestNotification>()
        let mcpNotifications = EventBox<MessageMcpNotification>()

        var capabilities: AgentCapabilities {
            AgentCapabilities(
                loadSession: true,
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
                )
            )
        }

        var info: Implementation? {
            Implementation(name: "FullParityAgent", version: "1.35.0")
        }

        var authMethods: [AuthMethod]? {
            [.agent(AgentAuthMethod(id: "oauth", name: "OAuth"))]
        }

        func createSession(request: NewSessionRequest) async throws -> NewSessionResponse {
            NewSessionResponse(sessionId: "sess-parity-1")
        }

        // swiftlint:disable:next function_body_length
        func handlePrompt(request: PromptRequest, context: AgentContext) async throws -> PromptResponse {
            // 1. Stream new v1 & v1-unstable session updates
            try await context.notify(notification: .subagentUpdate(SubagentUpdate(
                sessionId: "child-1",
                title: "Worker",
                state: .running(RunningStateUpdate())
            )))
            try await context.notify(notification: .sessionMessage(SessionMessage(
                messageId: "sm-1",
                senderSessionId: request.sessionId,
                recipientSessionId: "child-1",
                content: [.text(TextContent(text: "Analyze files"))]
            )))
            try await context.notify(notification: .sessionMessageChunk(SessionMessageChunk(
                messageId: "sm-1",
                content: .text(TextContent(text: "done"))
            )))
            try await context.notify(notification: .compactionUpdate(CompactionUpdate(
                compactionId: "cmp-1",
                status: .inProgress
            )))
            try await context.notify(notification: .compactionSummaryChunk(CompactionSummaryChunk(
                compactionId: "cmp-1",
                content: .text(TextContent(text: "Summary chunk"))
            )))
            try await context.notify(notification: .notice(Notice(
                severity: .info,
                title: "Ready"
            )))
            try await context.notify(notification: .promptSuggestionsUpdate(PromptSuggestionsUpdate(
                suggestions: [PromptSuggestion(prompt: [.text(TextContent(text: "Next?"))])]
            )))
            try await context.notify(notification: .cursorUpdate(CursorUpdate(
                cursorId: "cur-1",
                capabilities: CursorCapabilities(fork: CursorForkCapabilities())
            )))
            try await context.notify(notification: .planUpdateV2(PlanUpdateV2(
                plan: .markdown(id: "p-1", content: "# Plan", path: "/PLAN.md")
            )))
            try await context.notify(notification: .planRemoved(PlanRemovedUpdate(planId: "p-1")))

            // 2. Call client elicitation/create and elicitation/complete
            let elicitResp = try await context.createElicitation(CreateElicitationRequest(
                scope: .session(sessionId: request.sessionId, toolCallId: "tc-1"),
                mode: .form(requestedSchema: ElicitationSchema(title: "Approve")),
                message: "Proceed?"
            ))
            guard case .accept = elicitResp.action else {
                throw AgentError.internalError("Expected accept elicitation")
            }
            try await context.completeElicitation(CompleteElicitationNotification(elicitationId: "el-1"))

            // 3. Call client mcp/message
            let mcpResp = try await context.sendMcpMessage(MessageMcpRequest(
                serverId: "srv-1",
                requestId: "mcp-req-1",
                method: "tools/list",
                sessionId: request.sessionId
            ))
            guard case .result = mcpResp else {
                throw AgentError.internalError("Expected MCP result")
            }

            // 4. Call client terminal/*
            let createdTerm = try await context.terminalCreate(command: "/bin/echo", args: ["hi"])
            let termOut = try await context.terminalOutput(terminalId: createdTerm.terminalId, meta: nil)
            XCTAssertEqual(termOut.output, "hi\n")
            let termExit = try await context.terminalWaitForExit(terminalId: createdTerm.terminalId, meta: nil)
            XCTAssertEqual(termExit.exitCode, 0)
            _ = try await context.terminalKill(terminalId: createdTerm.terminalId, meta: nil)
            _ = try await context.terminalRelease(terminalId: createdTerm.terminalId, meta: nil)

            // 5. Push auth/status_update notification
            try await context.sendAuthStatusUpdate(AuthStatusUpdateNotification(
                state: .authenticated,
                accounts: [AuthAccount(label: "Primary", active: true)]
            ))

            return PromptResponse(stopReason: .endTurn)
        }

        func authenticate(request: AuthenticateRequest) async throws -> AuthenticateResponse {
            AuthenticateResponse()
        }

        func authStatus(request: AuthStatusRequest) async throws -> AuthStatusResponse {
            AuthStatusResponse(state: .authenticated, accounts: [AuthAccount(label: "Primary", active: true)])
        }

        func logout(request: LogoutRequest) async throws -> LogoutResponse {
            LogoutResponse()
        }

        func sessionStatus(request: SessionStatusRequest) async throws -> SessionStatusResponse {
            SessionStatusResponse(status: .open)
        }

        func sessionOptions(request: SessionOptionsRequest) async throws -> SessionOptionsResponse {
            SessionOptionsResponse(
                configOptions: [
                    .boolean(SessionConfigOptionBoolean(id: "fast", name: "Fast", currentValue: false))
                ]
            )
        }

        func setSessionTitle(request: SetSessionTitleRequest) async throws -> SetSessionTitleResponse {
            SetSessionTitleResponse(title: request.title)
        }

        func archiveSession(request: ArchiveSessionRequest) async throws -> ArchiveSessionResponse {
            ArchiveSessionResponse()
        }

        func unarchiveSession(request: UnarchiveSessionRequest) async throws -> UnarchiveSessionResponse {
            UnarchiveSessionResponse()
        }

        func closeSession(request: CloseSessionRequest) async throws -> CloseSessionResponse {
            CloseSessionResponse()
        }

        func deleteSession(request: DeleteSessionRequest) async throws -> DeleteSessionResponse {
            DeleteSessionResponse()
        }

        func handleCancel(notification: CancelNotification) async {
            await cancels.append(notification)
        }

        func handleCancelRequest(notification: CancelRequestNotification) async {
            await cancelRequests.append(notification)
        }

        func handleMcpMessageNotification(_ notification: MessageMcpNotification) async {
            await mcpNotifications.append(notification)
        }
    }

    private final class FullParityClient: Client, TerminalOperations, ElicitationOperations, McpOperations, @unchecked Sendable {
        let updates = EventBox<(SessionId, SessionUpdate)>()
        let authUpdates = EventBox<AuthStatusUpdateNotification>()
        let elicitationCompletions = EventBox<CompleteElicitationNotification>()
        let elicitationRequests = EventBox<CreateElicitationRequest>()
        let mcpRequests = EventBox<MessageMcpRequest>()

        var capabilities: ClientCapabilities {
            ClientCapabilities(
                fs: FileSystemCapability(readTextFile: true, writeTextFile: true),
                terminal: true,
                session: ClientSessionCapabilities(
                    compaction: CompactionCapabilities(),
                    configOptions: SessionConfigOptionsCapabilities(boolean: BooleanConfigOptionCapabilities()),
                    notices: NoticeCapabilities(),
                    promptSuggestions: PromptSuggestionsCapabilities(),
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
        }

        func onSessionUpdate(sessionId: SessionId, _ update: SessionUpdate) async {
            await updates.append((sessionId, update))
        }

        func onAuthStatusUpdate(_ notification: AuthStatusUpdateNotification) async {
            await authUpdates.append(notification)
        }

        func createElicitation(request: CreateElicitationRequest) async throws -> CreateElicitationResponse {
            await elicitationRequests.append(request)
            return CreateElicitationResponse(action: .accept(content: ["ok": .boolean(true)]))
        }

        func onElicitationComplete(_ notification: CompleteElicitationNotification) async {
            await elicitationCompletions.append(notification)
        }

        func handleMcpMessage(request: MessageMcpRequest) async throws -> MessageMcpResponse {
            await mcpRequests.append(request)
            return .result(.object(["tools": .array([])]))
        }

        func terminalCreate(request: CreateTerminalRequest) async throws -> CreateTerminalResponse {
            CreateTerminalResponse(terminalId: "term-1")
        }

        func terminalOutput(sessionId: SessionId, terminalId: String, meta: MetaField?) async throws -> TerminalOutputResponse {
            TerminalOutputResponse(output: "hi\n", truncated: false)
        }

        func terminalWaitForExit(sessionId: SessionId, terminalId: String, meta: MetaField?) async throws -> WaitForTerminalExitResponse {
            WaitForTerminalExitResponse(exitCode: 0)
        }

        func terminalKill(sessionId: SessionId, terminalId: String, meta: MetaField?) async throws -> KillTerminalCommandResponse {
            KillTerminalCommandResponse()
        }

        func terminalRelease(sessionId: SessionId, terminalId: String, meta: MetaField?) async throws -> ReleaseTerminalResponse {
            ReleaseTerminalResponse()
        }
    }

    // swiftlint:disable:next function_body_length
    func testFullV1AndUnstableBidirectionalRoundTrip() async throws {
        let clientToAgent = Pipe()
        let agentToClient = Pipe()

        let agentTransport = StdioTransport(
            input: clientToAgent.fileHandleForReading,
            output: agentToClient.fileHandleForWriting
        )
        let clientTransport = StdioTransport(
            input: agentToClient.fileHandleForReading,
            output: clientToAgent.fileHandleForWriting
        )

        let agent = FullParityAgent()
        let client = FullParityClient()

        let agentConn = AgentConnection(transport: agentTransport, agent: agent)
        let clientConn = ClientConnection(transport: clientTransport, client: client)

        try await agentConn.start()
        let agentInfo = try await clientConn.connect()
        XCTAssertEqual(agentInfo?.name, "FullParityAgent")

        let caps = await clientConn.agentCapabilities
        XCTAssertEqual(caps?.mcpCapabilities?.acp, true)
        XCTAssertNotNil(caps?.sessionCapabilities?.archive)
        XCTAssertNotNil(caps?.sessionCapabilities?.status)
        XCTAssertNotNil(caps?.sessionCapabilities?.options)
        XCTAssertNotNil(caps?.sessionCapabilities?.title)
        XCTAssertNotNil(caps?.sessionCapabilities?.systemPrompt?.mode?.override)
        XCTAssertEqual(caps?.auth?.status, true)

        // Auth lifecycle
        _ = try await clientConn.authenticate(methodId: "oauth")
        let authStat = try await clientConn.authStatus()
        XCTAssertEqual(authStat.state, .authenticated)
        XCTAssertEqual(authStat.accounts?.first?.label, "Primary")

        // Session options + create + lifecycle
        let opts = try await clientConn.sessionOptions(request: SessionOptionsRequest(cwd: "/tmp"))
        XCTAssertEqual(opts.configOptions?.count, 1)

        let created = try await clientConn.createSession(request: NewSessionRequest(
            cwd: "/tmp",
            mcpServers: [.acp(AcpMcpServer(name: "in-proc", serverId: "srv-1"))],
            systemPrompt: SystemPrompt(mode: .append, content: [.text(TextContent(text: "Hi"))])
        ))
        XCTAssertEqual(created.sessionId, "sess-parity-1")

        let status = try await clientConn.sessionStatus(sessionId: created.sessionId)
        XCTAssertEqual(status.status, .open)

        let titleResp = try await clientConn.setSessionTitle(sessionId: created.sessionId, title: "Parity Run")
        XCTAssertEqual(titleResp.title, "Parity Run")

        _ = try await clientConn.archiveSession(sessionId: created.sessionId)
        _ = try await clientConn.unarchiveSession(sessionId: created.sessionId)

        // Prompt exercises updates + elicitation + mcp/message + terminal/* + auth/status_update
        let promptResp = try await clientConn.prompt(request: PromptRequest(
            sessionId: created.sessionId,
            prompt: [.text(TextContent(text: "run parity"))]
        ))
        XCTAssertEqual(promptResp.stopReason, .endTurn)

        // Client -> agent notifications: cancel, $/cancel_request, mcp/message
        try await clientConn.cancel(sessionId: created.sessionId)
        try await clientConn.cancelRequest(requestId: .int(99))
        try await clientConn.sendMcpMessageNotification(MessageMcpNotification(
            serverId: "srv-1",
            requestId: "mcp-req-1",
            method: "notifications/progress"
        ))

        // Close, delete, logout
        _ = try await clientConn.closeSession(sessionId: created.sessionId)
        _ = try await clientConn.deleteSession(sessionId: created.sessionId)
        _ = try await clientConn.logout()

        try await Task.sleep(nanoseconds: 150_000_000)

        let updates = await client.updates.snapshot()
        let elicitationReqs = await client.elicitationRequests.snapshot()
        let elicitationDone = await client.elicitationCompletions.snapshot()
        let mcpReqs = await client.mcpRequests.snapshot()
        let authUpdates = await client.authUpdates.snapshot()
        let cancels = await agent.cancels.snapshot()
        let cancelReqs = await agent.cancelRequests.snapshot()
        let mcpNotifs = await agent.mcpNotifications.snapshot()

        XCTAssertEqual(updates.count, 10)
        XCTAssertEqual(elicitationReqs.count, 1)
        XCTAssertEqual(elicitationDone.count, 1)
        XCTAssertEqual(mcpReqs.count, 1)
        XCTAssertEqual(authUpdates.first?.state, .authenticated)

        XCTAssertEqual(cancels.first?.sessionId, created.sessionId)
        XCTAssertEqual(cancelReqs.first?.requestId, .int(99))
        XCTAssertEqual(mcpNotifs.first?.method, "notifications/progress")

        await clientConn.disconnect()
        await agentConn.stop()
        try? clientToAgent.fileHandleForWriting.close()
        try? agentToClient.fileHandleForWriting.close()
    }

    // MARK: - postInitialize

    func testPostInitializeSendsNotificationAfterSessionCreation() async throws {
        final class PostInitAgent: Agent, @unchecked Sendable {
            var capabilities: AgentCapabilities { AgentCapabilities() }
            var info: Implementation? { Implementation(name: "PostInitAgent", version: "1.0") }

            func createSession(request: NewSessionRequest) async throws -> NewSessionResponse {
                NewSessionResponse(sessionId: "sess-postinit-1")
            }

            func handlePrompt(request: PromptRequest, context: AgentContext) async throws -> PromptResponse {
                PromptResponse(stopReason: .endTurn)
            }

            func postInitialize(sessionId: SessionId, context: AgentContext) async {
                try? await context.notify(notification: .availableCommandsUpdate(
                    AvailableCommandsUpdate(availableCommands: [
                        AvailableCommand(name: "test-cmd", description: "A test command")
                    ])
                ))
            }
        }

        final class PostInitClient: Client, @unchecked Sendable {
            let updates = EventBox<SessionUpdate>()
            var capabilities: ClientCapabilities { ClientCapabilities() }

            func onSessionUpdate(_ update: SessionUpdate) async {
                await updates.append(update)
            }

            func onSessionUpdate(sessionId: SessionId, _ update: SessionUpdate) async {
                await updates.append(update)
            }
        }

        let clientToAgent = Pipe()
        let agentToClient = Pipe()

        let agentTransport = StdioTransport(
            input: clientToAgent.fileHandleForReading,
            output: agentToClient.fileHandleForWriting
        )
        let clientTransport = StdioTransport(
            input: agentToClient.fileHandleForReading,
            output: clientToAgent.fileHandleForWriting
        )

        let agent = PostInitAgent()
        let client = PostInitClient()

        let agentConn = AgentConnection(transport: agentTransport, agent: agent)
        let clientConn = ClientConnection(transport: clientTransport, client: client)

        try await agentConn.start()
        _ = try await clientConn.connect()

        _ = try await clientConn.createSession(request: NewSessionRequest(cwd: "/tmp", mcpServers: []))

        // Give postInitialize time to execute and notification to arrive
        try await Task.sleep(nanoseconds: 200_000_000)

        let received = await client.updates.snapshot()
        XCTAssertFalse(received.isEmpty, "Expected at least one update from postInitialize")
        let hasCommandsUpdate = received.contains { update in
            if case .availableCommandsUpdate(let cmd) = update {
                return cmd.availableCommands.first?.name == "test-cmd"
            }
            return false
        }
        XCTAssertTrue(hasCommandsUpdate, "Expected AvailableCommandsUpdate from postInitialize")

        await clientConn.disconnect()
        await agentConn.stop()
        try? clientToAgent.fileHandleForWriting.close()
        try? agentToClient.fileHandleForWriting.close()
    }
}
