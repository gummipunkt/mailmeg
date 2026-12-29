import AppKit
import XCTest

/// Drives the app in demo mode (no Google account needed) and records screenshots.
final class MailmegUITests: XCTestCase {
    private static let screenshotDirectory = URL(fileURLWithPath: "/tmp/mailmeg-screenshots", isDirectory: true)

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ arguments: [String], language: String = "de", environment: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + ["--lang=\(language)"]
        // The tests were written for the three columns; the Fokus layout has its own test.
        app.launchEnvironment["MAILMEG_LAYOUT"] = "classic"
        for (name, value) in environment { app.launchEnvironment[name] = value }
        app.launch()
        app.activate()
        return app
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A mouse click at the element's centre. The accessibility hit test XCUITest runs before
    /// `click()` reports controls in the panel below a conversation as covered by the scroll
    /// view above it; a real click reaches them.
    private func click(_ element: XCUIElement) {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
    }

    /// Switches the calendar's view with its menu shortcut (⌥⌘1 … ⌥⌘4).
    private func calendarMode(_ app: XCUIApplication, _ mode: String) {
        let keys = ["day": "1", "week": "2", "month": "3", "agenda": "4"]
        app.typeKey(keys[mode] ?? "2", modifierFlags: [.command, .option])
        usleep(500_000)
    }

    private func snapshot(_ name: String, of screenshot: XCUIScreenshot) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        try? FileManager.default.createDirectory(at: Self.screenshotDirectory, withIntermediateDirectories: true)
        try? screenshot.pngRepresentation.write(to: Self.screenshotDirectory.appendingPathComponent("\(name).png"))
    }

    func testSidebarSwitchesMailboxes() {
        let app = launch(["--demo"])

        let inboxThread = element(app, "thread.t-projektplan")
        XCTAssertTrue(inboxThread.waitForExistence(timeout: 20), "Inbox should list the demo conversations")
        inboxThread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10), "Selecting a conversation should open it")
        sleep(2)
        snapshot("1-posteingang", of: app.windows.firstMatch.screenshot())

        let sent = element(app, "sidebar.SENT")
        print("SIDEBAR-SENT element: \(sent.debugDescription)")
        sent.click()
        sleep(2)
        XCTAssertEqual(element(app, "mailbox.title").value as? String, "Gesendet", "The mailbox header should switch to „Gesendet“")
        snapshot("1b-nach-klick-gesendet", of: app.windows.firstMatch.screenshot())
        print("MAILBOX-TITLE after click: \(String(describing: element(app, "mailbox.title").value))")
        XCTAssertTrue(element(app, "thread.t-wohnung").waitForExistence(timeout: 10), "Clicking „Gesendet“ must show sent mail")
        XCTAssertFalse(element(app, "thread.t-projektplan").exists, "Inbox conversations must disappear after switching")

        element(app, "sidebar.Label_3").click()
        let travelThread = element(app, "thread.t-flug")
        XCTAssertTrue(travelThread.waitForExistence(timeout: 10), "Clicking a user label must show its conversations")
        travelThread.click()
        sleep(3)
        snapshot("2-label-reisen", of: app.windows.firstMatch.screenshot())

        element(app, "sidebar.INBOX").click()
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 10), "Going back to the inbox must work")
    }

    func testDarkMode() {
        let app = launch(["--demo", "--dark"])
        let thread = element(app, "thread.t-kaffee")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        sleep(2)
        snapshot("3-dunkel", of: app.windows.firstMatch.screenshot())
    }

    func testComposeWindow() {
        let app = launch(["--demo"])
        let compose = element(app, "compose")
        XCTAssertTrue(compose.waitForExistence(timeout: 20))
        // Wait until the account (incl. its Gmail aliases and signatures) has loaded.
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(1)
        compose.click()
        XCTAssertTrue(element(app, "compose.from").waitForExistence(timeout: 10), "The sender picker should list the Gmail aliases")
        let body = element(app, "compose.body")
        XCTAssertTrue(body.waitForExistence(timeout: 5))
        XCTAssertTrue((body.value as? String ?? "").contains("Alex Berger"), "The Gmail signature should be inserted")
        sleep(1)
        snapshot("4-neue-email", of: XCUIScreen.main.screenshot())
        // Close the compose window so it is not restored on the next launch.
        app.typeKey("w", modifierFlags: .command)
    }

    /// A file copied in the Finder and pasted into a message becomes an attachment (the same
    /// path a file dragged into the text takes), instead of its path being inserted.
    func testPastedFileBecomesAttachment() throws {
        let name = "Notiz-\(Int(Date().timeIntervalSince1970) % 100_000).txt"
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try "Hallo aus dem Finder".write(to: file, atomically: true, encoding: .utf8)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([file as NSURL])

        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(1)
        element(app, "compose").click()
        let body = element(app, "compose.body")
        XCTAssertTrue(body.waitForExistence(timeout: 10))
        body.click()
        app.typeKey("v", modifierFlags: .command)
        XCTAssertTrue(element(app, "compose.attachment.\(name)").waitForExistence(timeout: 10), "A pasted file is attached")
        XCTAssertFalse((body.value as? String ?? "").contains(name), "…and its path is not typed into the text")
        sleep(1)
        snapshot("24-datei-angehaengt", of: XCUIScreen.main.screenshot())
        NSPasteboard.general.clearContents()
        app.typeKey("w", modifierFlags: .command)
    }

    /// ⌘F searches inside the open conversation and unfolds the messages containing the text.
    func testFindInConversation() {
        let app = launch(["--demo"])
        let thread = element(app, "thread.t-kaffee")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        sleep(1)
        app.typeKey("f", modifierFlags: .command)
        let field = element(app, "detail.findField")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "⌘F opens the search of the conversation")
        app.typeText("neuen Job")
        // The first message says it, the second quotes it.
        let status = element(app, "detail.findStatus")
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        XCTAssertTrue(((status.value as? String) ?? status.label).contains("2"), "Two messages contain the text")
        sleep(1)
        snapshot("25-suche-in-konversation", of: app.windows.firstMatch.screenshot())
        app.typeKey(.escape, modifierFlags: [])
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: field)
        waitForExpectations(timeout: 5)
    }

    /// Solarized in light and dark: the colour family is a setting, passed here for the launch.
    func testSolarizedTheme() {
        for dark in [false, true] {
            let app = launch(["--demo", "-colorMood", "solarized"] + (dark ? ["--dark"] : []))
            let thread = element(app, "thread.t-projektplan")
            XCTAssertTrue(thread.waitForExistence(timeout: 20))
            thread.click()
            XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
            sleep(2)
            snapshot(dark ? "27-solarized-dunkel" : "26-solarized-hell", of: app.windows.firstMatch.screenshot())
            app.terminate()
        }
    }

    /// The Fokus layout: a rail instead of the sidebar, one list with the day next to it, and
    /// a conversation that takes the list's place and gives it back.
    func testFocusLayout() {
        let app = launch(["--demo"], environment: ["MAILMEG_LAYOUT": "focus"])
        let row = element(app, "thread.t-projektplan")
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        XCTAssertTrue(element(app, "focus.rail").exists, "The rail replaces the sidebar")
        XCTAssertTrue(element(app, "focus.day").exists, "The day is shown next to the inbox")
        XCTAssertTrue(element(app, "list.group.0").exists || element(app, "list.group.1").exists, "The list is grouped by day")
        sleep(1)
        snapshot("28-fokus-posteingang", of: XCUIScreen.main.screenshot())

        // A click opens the conversation in place of the list.
        row.click()
        let back = element(app, "focus.back")
        XCTAssertTrue(back.waitForExistence(timeout: 10), "A click shows the conversation with a way back")
        XCTAssertTrue(element(app, "detail.reply").waitForExistence(timeout: 10), "The conversation brings its actions")
        XCTAssertTrue(element(app, "focus.person.name").waitForExistence(timeout: 10), "The person is shown next to the conversation")
        sleep(2)
        snapshot("29-fokus-konversation", of: XCUIScreen.main.screenshot())

        // Back to the list.
        back.click()
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: element(app, "focus.back"))
        waitForExpectations(timeout: 10)
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Back shows the list again")

        // The rail switches mailboxes, slim and wide.
        element(app, "sidebar.SENT").click()
        let title = element(app, "mailbox.title")
        let sent = NSPredicate(format: "value == %@", "Gesendet")
        expectation(for: sent, evaluatedWith: title)
        waitForExpectations(timeout: 10)
        element(app, "rail.expand").click()
        let label = element(app, "sidebar.Label_3")
        XCTAssertTrue(label.waitForExistence(timeout: 5), "The wide rail lists the labels")
        sleep(1)
        snapshot("30-fokus-leiste-breit", of: XCUIScreen.main.screenshot())
        element(app, "rail.expand").click()
        element(app, "sidebar.INBOX").click()
        XCTAssertTrue(row.waitForExistence(timeout: 10))
    }

    /// The local server for assistants answers Model Context Protocol requests with the demo
    /// mailbox, offers what the access level allows and refuses a wrong token.
    func testAssistantServerAnswersMCP() throws {
        let port = 47833
        let app = launch(["--demo"], environment: ["MAILMEG_ASSISTANT": "\(port):uitest-token:drafts"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(2)

        func post(_ body: String, token: String = "uitest-token") -> (status: Int, json: [String: Any]) {
            var request = URLRequest(url: URL(string: "http://127.0.0.1:\(port)/mcp")!)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = Data(body.utf8)
            let done = expectation(description: "answer")
            let answer = Answer()
            URLSession.shared.dataTask(with: request) { data, response, _ in
                answer.status = (response as? HTTPURLResponse)?.statusCode ?? 0
                answer.json = (data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:]
                done.fulfill()
            }.resume()
            wait(for: [done], timeout: 20)
            return (answer.status, answer.json)
        }

        let initialize = post(#"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"uitest","version":"1"}}}"#)
        XCTAssertEqual(initialize.status, 200, "The server should run on the chosen port")
        let info = (initialize.json["result"] as? [String: Any])?["serverInfo"] as? [String: Any]
        XCTAssertEqual(info?["name"] as? String, "mailmeg")

        let list = post(#"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#)
        let tools = ((list.json["result"] as? [String: Any])?["tools"] as? [[String: Any]] ?? []).compactMap { $0["name"] as? String }
        XCTAssertTrue(tools.contains("search_emails") && tools.contains("list_events") && tools.contains("create_draft"), "Tools of the “drafts” level: \(tools)")
        XCTAssertFalse(tools.contains("send_email"), "Sending needs full access")

        let search = post(#"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"search_emails","arguments":{"query":"Projektplan"}}}"#)
        let content = ((search.json["result"] as? [String: Any])?["content"] as? [[String: Any]])?.first?["text"] as? String ?? ""
        XCTAssertTrue(content.contains("Projektplan Q4"), "The search should find the demo conversation: \(content.prefix(300))")

        XCTAssertEqual(post(#"{"jsonrpc":"2.0","id":4,"method":"ping"}"#, token: "wrong").status, 401, "A wrong token is refused")
    }

    func testOnboardingAndDemo() {
        let app = launch(["--onboarding"])
        let demoButton = element(app, "onboarding.demo")
        XCTAssertTrue(demoButton.waitForExistence(timeout: 20))
        sleep(1)
        snapshot("5-willkommen", of: app.windows.firstMatch.screenshot())
        demoButton.click()
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20), "The demo button should open the sample mailbox")
    }

    func testEnglishInterface() {
        let app = launch(["--demo"], language: "en")
        let thread = element(app, "thread.t-projektplan")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        XCTAssertEqual(element(app, "mailbox.title").value as? String, "Inbox")
        thread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        sleep(2)
        snapshot("6-english", of: app.windows.firstMatch.screenshot())

        element(app, "sidebar.SENT").click()
        XCTAssertTrue(element(app, "thread.t-wohnung").waitForExistence(timeout: 10))
        XCTAssertEqual(element(app, "mailbox.title").value as? String, "Sent")
    }

    func testDraftsAutosaveAndEdit() {
        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(1)

        // A new message is saved as a Gmail draft automatically.
        element(app, "compose").click()
        let subject = element(app, "compose.subject")
        XCTAssertTrue(subject.waitForExistence(timeout: 10))
        subject.click()
        subject.typeText("Testentwurf")
        let status = element(app, "compose.status")
        let saved = NSPredicate(format: "label CONTAINS[c] 'gesichert'")
        expectation(for: saved, evaluatedWith: status)
        waitForExpectations(timeout: 15)
        snapshot("7-entwurf-gesichert", of: XCUIScreen.main.screenshot())
        app.typeKey("w", modifierFlags: .command)

        // It shows up in Drafts and opens again on double-click.
        element(app, "sidebar.DRAFT").click()
        let savedDraft = element(app, "thread.t-draft-1")
        XCTAssertTrue(savedDraft.waitForExistence(timeout: 10), "The saved draft should be listed in Drafts")
        savedDraft.doubleClick()
        let body = element(app, "compose.body")
        XCTAssertTrue(body.waitForExistence(timeout: 10), "Double-clicking a draft should open it for editing")
        XCTAssertEqual(element(app, "compose.subject").value as? String, "Testentwurf")
        app.typeKey("w", modifierFlags: .command)

        // Drafts can also be edited from the conversation view.
        let existing = element(app, "thread.t-entwurf")
        XCTAssertTrue(existing.waitForExistence(timeout: 10))
        existing.click()
        let edit = element(app, "draft.edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        edit.click()
        XCTAssertTrue(element(app, "compose.body").waitForExistence(timeout: 10))
        XCTAssertTrue((element(app, "compose.body").value as? String ?? "").contains("Angebot"))
    }

    func testSourceHeadersAndRecipientDetails() {
        let app = launch(["--demo"])
        let thread = element(app, "thread.t-projektplan")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        sleep(1)

        // The exact address the message went to is listed in the details.
        let details = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'message.details.'")).firstMatch
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        details.click()
        XCTAssertTrue(element(app, "message.detailsGrid").waitForExistence(timeout: 5), "Clicking the recipients should show the details")
        let ownAddress = NSPredicate(format: "value CONTAINS 'alex@example.com' OR label CONTAINS 'alex@example.com'")
        XCTAssertTrue(app.staticTexts.matching(ownAddress).firstMatch.exists, "The own address should be shown, not just „mich“")
        sleep(1)
        snapshot("8-details-empfaenger", of: app.windows.firstMatch.screenshot())

        // Message source (⌥⌘U), then switch to the header list.
        app.typeKey("u", modifierFlags: [.command, .option])
        let source = app.textViews["source.text"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: 10), "⌥⌘U should open the message source")
        XCTAssertTrue((source.value as? String ?? "").contains("Delivered-To: alex@example.com"))
        sleep(1)
        snapshot("9-quelltext", of: XCUIScreen.main.screenshot())
        app.typeKey("w", modifierFlags: .command)

        app.typeKey("h", modifierFlags: [.command, .shift])
        XCTAssertTrue(element(app, "source.headers").waitForExistence(timeout: 10), "⇧⌘H should list the headers")
        sleep(1)
        snapshot("10-header", of: XCUIScreen.main.screenshot())
        app.typeKey("w", modifierFlags: .command)

        // Next / previous conversation.
        let next = element(app, "detail.next")
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.click()
        sleep(1)
        XCTAssertNotEqual(element(app, "detail.subject").value as? String, "Projektplan Q4")
    }

    func testRichTextFormatting() {
        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(1)
        element(app, "compose").click()
        let body = element(app, "compose.body")
        XCTAssertTrue(body.waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, "format.bold").exists, "The format bar should be shown")
        body.click()
        app.typeKey(.upArrow, modifierFlags: .command)
        app.typeKey("b", modifierFlags: .command)
        XCTAssertEqual(element(app, "format.bold").value as? String, "on", "The bar shows that bold is on")
        body.typeText("Fett ")
        app.typeKey("b", modifierFlags: .command)
        app.typeKey("i", modifierFlags: .command)
        body.typeText("kursiv")
        app.typeKey("i", modifierFlags: .command)
        body.typeText("\n")
        element(app, "format.bullets").click()
        body.typeText("Punkt eins\nPunkt zwei\n")
        XCTAssertTrue((body.value as? String ?? "").contains("• Punkt eins\n• Punkt zwei"), "Lists should continue on Return")
        // Another font for what comes next.
        element(app, "format.bullets").click()
        element(app, "format.font").click()
        let georgia = app.menuItems["Georgia"]
        XCTAssertTrue(georgia.waitForExistence(timeout: 5), "The font menu lists fonts")
        georgia.click()
        body.typeText("In Georgia gesetzt")
        sleep(1)
        snapshot("11-rich-text", of: XCUIScreen.main.screenshot())
        app.typeKey("w", modifierFlags: .command)
        let closed = NSPredicate(format: "exists == false")
        expectation(for: closed, evaluatedWith: body)
        waitForExpectations(timeout: 10)
    }

    /// yyyy-MM-dd of a day relative to today, as used in the mini calendar's identifiers.
    private func dayID(_ offset: Int) -> String {
        let day = Calendar.current.date(byAdding: .day, value: offset, to: Date())!
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    func testCalendarWeekDayAndAnswer() {
        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        XCTAssertTrue(element(app, "sidebar.today").waitForExistence(timeout: 10), "Today's events should be listed in the sidebar")

        element(app, "section.calendar").click()
        XCTAssertTrue(element(app, "calendar.title").waitForExistence(timeout: 10), "The calendar tab should open")
        XCTAssertTrue(element(app, "waiting.design-review").waitForExistence(timeout: 10), "Unanswered invitations are listed in the sidebar")
        // The design review is two days from now.
        let reviewDay = element(app, "calendar.day.\(dayID(2))")
        XCTAssertTrue(reviewDay.waitForExistence(timeout: 10))
        reviewDay.click()
        calendarMode(app, "week")
        let review = element(app, "event.design-review")
        XCTAssertTrue(review.waitForExistence(timeout: 10), "The week should show the demo events")
        sleep(1)
        snapshot("12-kalender-woche", of: app.windows.firstMatch.screenshot())

        review.click()
        XCTAssertTrue(element(app, "event.detail").waitForExistence(timeout: 5), "Clicking an event should show its details")
        let accept = element(app, "invitation.accept")
        XCTAssertTrue(accept.waitForExistence(timeout: 5), "Invited events can be answered")
        accept.click()
        sleep(1)
        snapshot("13-kalender-termin", of: app.windows.firstMatch.screenshot())
        app.typeKey(.escape, modifierFlags: [])

        calendarMode(app, "day")
        XCTAssertTrue(element(app, "event.design-review").waitForExistence(timeout: 5))
        sleep(1)
        snapshot("14-kalender-tag", of: app.windows.firstMatch.screenshot())

        // The other open invitation, from the sidebar.
        element(app, "waiting.quarterly").click()
        XCTAssertTrue(element(app, "event.detail").waitForExistence(timeout: 5), "A waiting invitation opens its details")
        app.typeKey(.escape, modifierFlags: [])

        calendarMode(app, "agenda")
        XCTAssertTrue(element(app, "agenda.quarterly").waitForExistence(timeout: 5), "The agenda lists the coming days")
        sleep(1)
        snapshot("19-kalender-agenda", of: app.windows.firstMatch.screenshot())

        // Back to mail with the tab.
        element(app, "section.mail").click()
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 10), "The mail tab keeps the mailbox")
        element(app, "section.calendar").click()
        calendarMode(app, "week")
    }

    func testInlineReplyAndCollapsedQuotes() {
        let app = launch(["--demo"])
        let thread = element(app, "thread.t-kaffee")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        sleep(2)
        // Newest message on top, earlier messages quoted in it folded away.
        snapshot("22-zitate-eingeklappt", of: app.windows.firstMatch.screenshot())

        // By default a reply is written below the conversation, in the main window.
        element(app, "detail.reply").click()
        XCTAssertTrue(element(app, "compose.inlineTitle").waitForExistence(timeout: 10), "Reply should open below the conversation")
        let body = element(app, "compose.body")
        XCTAssertTrue(body.waitForExistence(timeout: 5))
        XCTAssertTrue((element(app, "compose.to").value as? String ?? "").contains("jonas@example.org"), "The reply goes to the sender")
        // The editor has the focus, with the cursor above the quoted message.
        sleep(1)
        app.typeText("Bis Donnerstag!")
        XCTAssertTrue((body.value as? String ?? "").hasPrefix("Bis Donnerstag!"), "Typing goes into the reply, above the quote")
        sleep(1)
        snapshot("23-antwort-im-hauptfenster", of: app.windows.firstMatch.screenshot())
        click(element(app, "compose.send"))
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: element(app, "compose.inlineTitle"))
        waitForExpectations(timeout: 15)
        XCTAssertTrue(element(app, "quickReply").waitForExistence(timeout: 10), "After sending, the quick reply field is back")

        // The editor can be closed again without sending.
        element(app, "detail.reply").click()
        XCTAssertTrue(element(app, "compose.close").waitForExistence(timeout: 10))
        click(element(app, "compose.close"))
        expectation(for: gone, evaluatedWith: element(app, "compose.inlineTitle"))
        waitForExpectations(timeout: 10)
    }

    func testReplyInOwnWindowSetting() {
        // The setting, passed for this launch only.
        let app = launch(["--demo", "-replyInWindow", "YES"])
        let thread = element(app, "thread.t-kaffee")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "detail.reply").waitForExistence(timeout: 10))
        sleep(1)
        element(app, "detail.reply").click()
        XCTAssertTrue(element(app, "compose.body").waitForExistence(timeout: 10), "Reply should open in a window")
        XCTAssertFalse(element(app, "compose.inlineTitle").exists, "…and not below the conversation")
        XCTAssertTrue(element(app, "compose.subject").exists, "The window shows the subject")
        app.typeKey("w", modifierFlags: .command)
    }

    func testAddressSuggestions() {
        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(1)
        element(app, "compose").click()
        let to = element(app, "compose.to")
        XCTAssertTrue(to.waitForExistence(timeout: 10))
        to.click()
        to.typeText("ann")
        let anna = element(app, "suggestion.anna.becker@example.com")
        XCTAssertTrue(anna.waitForExistence(timeout: 5), "People from the mailbox are suggested")
        sleep(1)
        snapshot("21-adressvorschlaege", of: XCUIScreen.main.screenshot())
        anna.click()
        XCTAssertTrue((to.value as? String ?? "").contains("Anna Becker <anna.becker@example.com>, "), "Clicking a suggestion fills in the address")

        to.typeText("jon")
        XCTAssertTrue(element(app, "suggestion.jonas@example.org").waitForExistence(timeout: 5))
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue((to.value as? String ?? "").contains("jonas@example.org"), "Return takes the highlighted suggestion")
        app.typeKey("w", modifierFlags: .command)
    }

    func testSelectSearchResultsAndBulkActions() {
        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        let search = element(app, "mailbox.search")
        search.click()
        search.typeText("Q4\r")
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: element(app, "thread.t-kaffee"))
        waitForExpectations(timeout: 10)

        // Select all results with the button under the search field.
        let selectAll = element(app, "list.selectAll")
        XCTAssertTrue(selectAll.waitForExistence(timeout: 10), "Search results offer “Select All”")
        selectAll.click()
        let count = element(app, "selection.count")
        XCTAssertTrue(count.waitForExistence(timeout: 10), "Several selected conversations show the bulk actions")
        XCTAssertTrue(((count.value as? String) ?? count.label).contains("2"), "Both Q4 conversations are selected")
        sleep(1)
        snapshot("20-auswahl", of: app.windows.firstMatch.screenshot())

        element(app, "selection.archive").click()
        expectation(for: gone, evaluatedWith: element(app, "thread.t-projektplan"))
        expectation(for: gone, evaluatedWith: element(app, "thread.t-einladung"))
        waitForExpectations(timeout: 10)

        // Back to the inbox, then ⌘A in the list.
        search.click()
        app.typeKey("a", modifierFlags: .command)
        app.typeKey(.delete, modifierFlags: [])
        let coffee = element(app, "thread.t-kaffee")
        XCTAssertTrue(coffee.waitForExistence(timeout: 10))
        coffee.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        coffee.click()
        app.typeKey("a", modifierFlags: .command)
        XCTAssertTrue(element(app, "selection.count").waitForExistence(timeout: 10), "⌘A selects all conversations of the list")
        XCTAssertTrue(element(app, "list.clearSelection").exists)
        element(app, "list.clearSelection").click()
        expectation(for: gone, evaluatedWith: element(app, "selection.count"))
        waitForExpectations(timeout: 10)
    }

    /// Conversations can be dragged onto a label and deleted with the Delete key, ⌘Z brings
    /// them back; ⌘F leads to the search, several attachments offer “Save All”.
    func testDragToLabelUndoFindAndSaveAll() {
        let app = launch(["--demo"])
        let coffee = element(app, "thread.t-kaffee")
        XCTAssertTrue(coffee.waitForExistence(timeout: 20))
        let label = element(app, "sidebar.Label_3")
        XCTAssertTrue(label.waitForExistence(timeout: 10))
        let gone = NSPredicate(format: "exists == false")

        // A synthesized drag does not always start on the first try (the press can be taken
        // as a plain click); a drag that did not start changes nothing, so try again.
        var dropped = false
        for _ in 0..<3 where !dropped {
            coffee.press(forDuration: 0.8, thenDragTo: label, withVelocity: .slow, thenHoldForDuration: 0.8)
            let left = XCTNSPredicateExpectation(predicate: gone, object: coffee)
            dropped = XCTWaiter().wait(for: [left], timeout: 5) == .completed
        }
        XCTAssertTrue(dropped, "Dragging a conversation onto a label takes it out of the inbox")
        label.click()
        XCTAssertTrue(coffee.waitForExistence(timeout: 10), "The dragged conversation is filed under the label")
        sleep(1)
        snapshot("22-drag-auf-label", of: app.windows.firstMatch.screenshot())

        // ⌘Z takes it out of the label again and back into the inbox.
        app.typeKey("z", modifierFlags: .command)
        expectation(for: gone, evaluatedWith: coffee)
        waitForExpectations(timeout: 10)
        element(app, "sidebar.INBOX").click()
        XCTAssertTrue(coffee.waitForExistence(timeout: 10), "Undo moves the conversation back to the inbox")

        // The Delete key moves the selected conversation to the trash; ⌘Z restores it in place.
        coffee.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        coffee.click()
        app.typeKey(.delete, modifierFlags: [])
        expectation(for: gone, evaluatedWith: coffee)
        waitForExpectations(timeout: 10)
        app.typeKey("z", modifierFlags: .command)
        XCTAssertTrue(coffee.waitForExistence(timeout: 10), "⌘Z restores a deleted conversation")

        // ⌥⌘F puts the cursor into the mailbox search (⌘F looks inside the open conversation).
        app.typeKey("f", modifierFlags: [.command, .option])
        app.typeText("Fotos\r")
        expectation(for: gone, evaluatedWith: coffee)
        waitForExpectations(timeout: 10)
        let photos = element(app, "thread.t-fotos")
        XCTAssertTrue(photos.waitForExistence(timeout: 10), "⌥⌘F focuses the mailbox search")
        photos.click()
        XCTAssertTrue(element(app, "attachments.saveAll").waitForExistence(timeout: 10), "Several attachments offer “Save All”")
        sleep(1)
        snapshot("23-alle-sichern", of: app.windows.firstMatch.screenshot())
    }

    func testInvitationCardInEmail() {
        let app = launch(["--demo"])
        let thread = element(app, "thread.t-einladung")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "invitation.card").waitForExistence(timeout: 10), "Invitations should be shown as a card")
        let accept = element(app, "invitation.accept")
        XCTAssertTrue(accept.waitForExistence(timeout: 10), "The answer buttons appear once the event is found in the calendar")
        accept.click()
        XCTAssertTrue(element(app, "invitation.status").waitForExistence(timeout: 10), "The answer should be shown on the card")
        sleep(1)
        snapshot("15-einladung", of: app.windows.firstMatch.screenshot())
    }

    func testCreateEventFromEmail() {
        let app = launch(["--demo"])
        let thread = element(app, "thread.t-projektplan")
        XCTAssertTrue(thread.waitForExistence(timeout: 20))
        thread.click()
        XCTAssertTrue(element(app, "detail.subject").waitForExistence(timeout: 10))
        sleep(1)

        app.typeKey("e", modifierFlags: [.command, .option])
        let title = element(app, "event.title")
        XCTAssertTrue(title.waitForExistence(timeout: 10), "⌥⌘E should open a new event for the email")
        XCTAssertEqual(title.value as? String, "Projektplan Q4")
        XCTAssertTrue((element(app, "event.attendees").value as? String ?? "").contains("anna.becker@example.com"), "The people of the email are invited")
        sleep(1)
        snapshot("16-termin-aus-email", of: XCUIScreen.main.screenshot())
        element(app, "event.save").click()
        let closed = NSPredicate(format: "exists == false")
        expectation(for: closed, evaluatedWith: title)
        waitForExpectations(timeout: 10)

        app.typeKey("2", modifierFlags: .command)
        XCTAssertTrue(element(app, "calendar.title").waitForExistence(timeout: 10), "⌘2 should open the calendar")
        calendarMode(app, "agenda")
        XCTAssertTrue(element(app, "agenda.demo-new-1").waitForExistence(timeout: 10), "The new event should be in the calendar")
        calendarMode(app, "week")
    }

    func testEditDeleteEventAndMonthView() {
        let app = launch(["--demo"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        element(app, "section.calendar").click()
        // Lunch with Mia is tomorrow at 12:30.
        let tomorrow = element(app, "calendar.day.\(dayID(1))")
        XCTAssertTrue(tomorrow.waitForExistence(timeout: 10))
        tomorrow.click()
        calendarMode(app, "day")
        let lunch = element(app, "event.lunch")
        XCTAssertTrue(lunch.waitForExistence(timeout: 10))
        lunch.click()
        let edit = element(app, "event.edit")
        XCTAssertTrue(edit.waitForExistence(timeout: 5), "Own events can be edited")
        edit.click()

        let title = element(app, "event.title")
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.value as? String, "Mittagessen mit Mia")
        title.click()
        app.typeKey("a", modifierFlags: .command)
        title.typeText("Mittagessen mit Mia und Jonas")
        sleep(1)
        snapshot("17-termin-bearbeiten", of: XCUIScreen.main.screenshot())
        element(app, "event.save").click()
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: title)
        waitForExpectations(timeout: 10)

        // The change is kept: open the editor again.
        let edited = element(app, "event.lunch")
        XCTAssertTrue(edited.waitForExistence(timeout: 5))
        if !element(app, "event.edit").exists { edited.click() }
        XCTAssertTrue(element(app, "event.edit").waitForExistence(timeout: 5))
        element(app, "event.edit").click()
        XCTAssertTrue(element(app, "event.title").waitForExistence(timeout: 10))
        XCTAssertEqual(element(app, "event.title").value as? String, "Mittagessen mit Mia und Jonas")

        // Delete it.
        element(app, "event.delete").click()
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Löschen'")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.click()
        expectation(for: gone, evaluatedWith: element(app, "event.lunch"))
        waitForExpectations(timeout: 10)

        calendarMode(app, "month")
        XCTAssertTrue(element(app, "calendar.month").waitForExistence(timeout: 5), "The month view should open")
        sleep(1)
        snapshot("18-kalender-monat", of: app.windows.firstMatch.screenshot())
        calendarMode(app, "week")
    }

    func testSendFileViaGoogleDrive() {
        let app = launch(["--demo", "--drive-test-file"])
        XCTAssertTrue(element(app, "thread.t-projektplan").waitForExistence(timeout: 20))
        sleep(1)
        element(app, "compose").click()
        let to = element(app, "compose.to")
        XCTAssertTrue(to.waitForExistence(timeout: 10))
        to.click()
        to.typeText("anna.becker@example.com")
        let subject = element(app, "compose.subject")
        subject.click()
        subject.typeText("Unterlagen")

        element(app, "compose.drive").click()
        let file = element(app, "drive.file.Projektunterlagen.zip")
        XCTAssertTrue(file.waitForExistence(timeout: 15), "The file should be uploaded to Google Drive and shown as a link")
        XCTAssertTrue(element(app, "drive.sharing").exists, "The sharing choice should be offered")
        sleep(1)
        snapshot("19-google-drive", of: XCUIScreen.main.screenshot())

        element(app, "compose.send").click()
        let sent = NSPredicate(format: "exists == false")
        expectation(for: sent, evaluatedWith: element(app, "compose.subject"))
        waitForExpectations(timeout: 15)
    }
}

/// What the assistant server sent back; filled in by the network callback.
private final class Answer: @unchecked Sendable {
    var status = 0
    var json: [String: Any] = [:]
}
