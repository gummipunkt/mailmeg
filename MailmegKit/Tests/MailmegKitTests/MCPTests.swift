import XCTest
@testable import MailmegKit

final class MCPTests: XCTestCase {
    private func makeAccount(api: MockTransport) -> MCPAccount {
        let config = GoogleOAuthConfig(clientID: "1234-abc.apps.googleusercontent.com")
        let tokens = TokenManager(
            tokens: OAuthTokens(accessToken: "token", refreshToken: "rt", expiresAt: Date().addingTimeInterval(3600)),
            oauth: GoogleOAuthClient(config: config, transport: MockTransport([{ _ in (200, Data("{}".utf8)) }])),
            onUpdate: { _ in }
        )
        let gmail = GmailClient(tokens: tokens, transport: api, sleep: { _ in })
        return MCPAccount(email: "alex@example.com", gmail: gmail, calendar: CalendarClient(api: gmail))
    }

    private func makeServer(access: MCPAccess, api: MockTransport = MockTransport([{ _ in (404, Data("{}".utf8)) }])) -> MCPServer {
        let account = makeAccount(api: api)
        let toolbox = MailmegToolbox(
            accounts: { [account] },
            access: { access },
            now: { Date(timeIntervalSince1970: 1_800_000_000) },
            timeZone: TimeZone(identifier: "Europe/Berlin")!
        )
        return MCPServer(name: "mailmeg", title: "MailMeG", version: "1.0", instructions: MailmegToolbox.instructions, provider: toolbox)
    }

    private func send(_ json: String, to server: MCPServer) async throws -> JSONValue? {
        guard let data = await server.handle(Data(json.utf8)) else { return nil }
        return try JSONDecoder().decode(JSONValue.self, from: data)
    }

    func testInitializeEchoesAKnownProtocolVersion() async throws {
        let server = makeServer(access: .readOnly)
        let response = try await send(#"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}"#, to: server)
        XCTAssertEqual(response?["id"], .number(1))
        XCTAssertEqual(response?["result"]?["protocolVersion"]?.stringValue, "2025-03-26")
        XCTAssertEqual(response?["result"]?["serverInfo"]?["name"]?.stringValue, "mailmeg")
        XCTAssertNotNil(response?["result"]?["capabilities"]?["tools"])

        let unknown = try await send(#"{"jsonrpc":"2.0","id":"a","method":"initialize","params":{"protocolVersion":"1999-01-01"}}"#, to: server)
        XCTAssertEqual(unknown?["id"], .string("a"))
        XCTAssertEqual(unknown?["result"]?["protocolVersion"]?.stringValue, MCPServer.protocolVersions[0])
    }

    func testNotificationsGetNoAnswerAndUnknownMethodsAnError() async throws {
        let server = makeServer(access: .readOnly)
        let none = try await send(#"{"jsonrpc":"2.0","method":"notifications/initialized"}"#, to: server)
        XCTAssertNil(none)
        let error = try await send(#"{"jsonrpc":"2.0","id":7,"method":"does/not/exist"}"#, to: server)
        XCTAssertEqual(error?["error"]?["code"]?.intValue, -32601)
        let broken = try await send("{not json", to: server)
        XCTAssertEqual(broken?["error"]?["code"]?.intValue, -32700)
    }

    func testToolListFollowsTheAccessLevel() async throws {
        func names(_ access: MCPAccess) async throws -> Set<String> {
            let response = try await send(#"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#, to: makeServer(access: access))
            return Set((response?["result"]?["tools"]?.arrayValue ?? []).compactMap { $0["name"]?.stringValue })
        }
        let readOnly = try await names(.readOnly)
        XCTAssertTrue(readOnly.isSuperset(of: ["list_accounts", "search_emails", "get_thread", "list_calendars", "list_events"]))
        XCTAssertFalse(readOnly.contains("create_draft"))
        XCTAssertFalse(readOnly.contains("send_email"))

        let drafts = try await names(.drafts)
        XCTAssertTrue(drafts.isSuperset(of: ["create_draft", "create_event"]))
        XCTAssertFalse(drafts.contains("send_email"))
        XCTAssertFalse(drafts.contains("modify_thread"))

        let full = try await names(.full)
        XCTAssertTrue(full.isSuperset(of: ["send_email", "modify_thread", "respond_to_event", "delete_event"]))
    }

    func testAToolAboveTheAccessLevelIsRefused() async throws {
        let api = MockTransport([{ _ in
            XCTFail("Nothing may reach Gmail")
            return (500, Data())
        }])
        let server = makeServer(access: .readOnly, api: api)
        let response = try await send(#"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"send_email","arguments":{"to":["a@example.com"],"body":"Hi"}}}"#, to: server)
        XCTAssertEqual(response?["result"]?["isError"]?.boolValue, true)
        XCTAssertEqual(api.requestCount, 0)
    }

    func testSearchEmailsListsConversations() async throws {
        let api = MockTransport([
            { request in
                let components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
                XCTAssertEqual(components.path, "/gmail/v1/users/me/threads")
                XCTAssertEqual(components.queryItems?.first { $0.name == "q" }?.value, "from:anna")
                XCTAssertEqual(components.queryItems?.first { $0.name == "labelIds" }?.value, "INBOX")
                XCTAssertEqual(components.queryItems?.first { $0.name == "maxResults" }?.value, "5")
                return (200, Data(#"{"threads":[{"id":"t1","snippet":"hi","historyId":"5"}]}"#.utf8))
            },
            { request in
                XCTAssertTrue(request.url!.path.hasSuffix("/threads/t1"))
                let thread = #"""
                {"id":"t1","historyId":"5","messages":[{"id":"m1","threadId":"t1","labelIds":["INBOX","UNREAD"],"snippet":"Plan attached","internalDate":"1800000000000",
                "payload":{"mimeType":"text/plain","headers":[{"name":"From","value":"Anna Becker <anna@example.com>"},{"name":"To","value":"alex@example.com"},{"name":"Subject","value":"Project plan"}]}}]}
                """#
                return (200, Data(thread.utf8))
            },
        ])
        let server = makeServer(access: .readOnly, api: api)
        let response = try await send(#"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"search_emails","arguments":{"query":"from:anna","label":"inbox","max_results":5}}}"#, to: server)
        XCTAssertEqual(response?["result"]?["isError"]?.boolValue, false)
        let text = response?["result"]?["content"]?.arrayValue?.first?["text"]?.stringValue ?? ""
        let result = try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8))
        let thread = result["threads"]?.arrayValue?.first
        XCTAssertEqual(thread?["thread_id"]?.stringValue, "t1")
        XCTAssertEqual(thread?["subject"]?.stringValue, "Project plan")
        XCTAssertEqual(thread?["unread"]?.boolValue, true)
        XCTAssertEqual(result["account"]?.stringValue, "alex@example.com")
    }

    func testCreateDraftSavesWithoutSending() async throws {
        let api = MockTransport([{ request in
            XCTAssertTrue(request.url!.path.hasSuffix("/drafts"), "A draft goes to the drafts endpoint, not to messages/send: \(request.url!.path)")
            XCTAssertEqual(request.httpMethod, "POST")
            return (200, Data(#"{"id":"d1","message":{"id":"m9","threadId":"t9"}}"#.utf8))
        }])
        let server = makeServer(access: .drafts, api: api)
        let response = try await send(#"{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"create_draft","arguments":{"to":"Anna <anna@example.com>","subject":"Hello","body":"See you on Thursday."}}}"#, to: server)
        XCTAssertEqual(response?["result"]?["isError"]?.boolValue, false)
        let text = response?["result"]?["content"]?.arrayValue?.first?["text"]?.stringValue ?? ""
        XCTAssertTrue(text.contains("d1"))
        XCTAssertTrue(text.contains("not sent"))
        XCTAssertEqual(api.requestCount, 1)
    }

    func testTimesAreReadAsDaysOrMoments() {
        let toolbox = MailmegToolbox(accounts: { [] }, access: { .readOnly }, timeZone: TimeZone(identifier: "Europe/Berlin")!)
        XCTAssertEqual(toolbox.parseTime("2027-01-15")?.isDay, true)
        XCTAssertEqual(toolbox.parseTime("2027-01-15T09:00:00+01:00")?.isDay, false)
        XCTAssertEqual(toolbox.parseTime("2027-01-15T09:00:00+01:00")?.date, toolbox.parseTime("2027-01-15T09:00")?.date)
        XCTAssertNil(toolbox.parseTime("next Tuesday"))
    }

    func testJSONValueKeepsWholeNumbersWhole() throws {
        let value: JSONValue = ["id": 3, "ratio": 0.5, "name": "x", "list": [true, nil]]
        let text = value.text()
        XCTAssertEqual(text, #"{"id":3,"list":[true,null],"name":"x","ratio":0.5}"#)
        XCTAssertEqual(try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8)), value)
    }
}

final class MCPHTTPTests: XCTestCase {
    private struct NoTools: MCPToolProvider {
        func tools() async -> [MCPToolDefinition] { [] }
        func call(_ name: String, arguments: JSONValue) async throws -> String? { nil }
    }

    private var handler: MCPHTTPHandler {
        MCPHTTPHandler(server: MCPServer(name: "mailmeg", title: "MailMeG", version: "1", instructions: "", provider: NoTools()), token: "secret")
    }

    private func request(_ method: String = "POST", path: String = "/mcp", headers: [String: String] = [:], body: String = "") -> LocalHTTPRequest {
        var all = ["host": "127.0.0.1:47821", "authorization": "Bearer secret"]
        for (name, value) in headers { all[name] = value }
        return LocalHTTPRequest(method: method, path: path, headers: all, body: Data(body.utf8))
    }

    func testParsesARequestOnceItIsComplete() {
        let text = "POST /mcp?x=1 HTTP/1.1\r\nHost: 127.0.0.1:47821\r\nContent-Type: application/json\r\nContent-Length: 7\r\n\r\n{\"a\":1}"
        XCTAssertEqual(LocalHTTPRequest.parse(Data(text.dropLast(3).utf8)), .incomplete)
        XCTAssertEqual(LocalHTTPRequest.parse(Data("POST /mcp HTTP/1.1\r\nHost: x".utf8)), .incomplete)
        guard case .complete(let request) = LocalHTTPRequest.parse(Data(text.utf8)) else { return XCTFail("complete request expected") }
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.path, "/mcp")
        XCTAssertEqual(request.headers["content-type"], "application/json")
        XCTAssertEqual(String(data: request.body, encoding: .utf8), "{\"a\":1}")
        XCTAssertEqual(LocalHTTPRequest.parse(Data("nonsense\r\n\r\n".utf8)), .invalid)
    }

    func testAnswersAnInitializeRequest() async throws {
        let response = await handler.respond(to: request(body: #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#))
        XCTAssertEqual(response.status, 200)
        XCTAssertEqual(response.headers["Content-Type"], "application/json")
        let value = try JSONDecoder().decode(JSONValue.self, from: response.body)
        XCTAssertEqual(value["id"], .number(1))
        let bytes = String(data: response.serialized(), encoding: .utf8) ?? ""
        XCTAssertTrue(bytes.hasPrefix("HTTP/1.1 200 OK\r\n"))
        XCTAssertTrue(bytes.contains("Content-Length: \(response.body.count)\r\n"))
    }

    func testNotificationsAreAccepted() async {
        let response = await handler.respond(to: request(body: #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#))
        XCTAssertEqual(response.status, 202)
        XCTAssertTrue(response.body.isEmpty)
    }

    func testRefusesWithoutTheTokenAndFromWebPages() async {
        let noToken = await handler.respond(to: request(headers: ["authorization": "Bearer wrong"]))
        XCTAssertEqual(noToken.status, 401)
        let webPage = await handler.respond(to: request(headers: ["origin": "https://evil.example"]))
        XCTAssertEqual(webPage.status, 403)
        let rebinding = await handler.respond(to: request(headers: ["host": "evil.example:47821"]))
        XCTAssertEqual(rebinding.status, 403)
        let localPage = await handler.respond(to: request(headers: ["origin": "http://localhost:3000"], body: #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#))
        XCTAssertEqual(localPage.status, 200)
        let get = await handler.respond(to: request("GET"))
        XCTAssertEqual(get.status, 405)
        let elsewhere = await handler.respond(to: request(path: "/"))
        XCTAssertEqual(elsewhere.status, 404)
    }
}
