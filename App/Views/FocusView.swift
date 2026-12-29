import AppKit
import MailmegKit
import SwiftUI

/// The Fokus layout of the mail tab. Instead of three columns there is a slim rail with the
/// mailboxes, one wide list with the day next to it, and a conversation that takes the
/// list's place when it is opened – with the person one is writing with at its side.
struct FocusMailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.windowSize) private var windowSize

    private var isReading: Bool { model.isReading && !model.isMultipleSelection }

    var body: some View {
        HStack(spacing: 0) {
            FocusRail()
                .zIndex(1)
            ZStack {
                // The list stays in place underneath an open conversation: it keeps its
                // scroll position and the keyboard.
                inbox
                    .opacity(isReading ? 0 : 1)
                    .allowsHitTesting(!isReading)
                    .accessibilityHidden(isReading)
                if isReading {
                    reading
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.16), value: isReading)
        }
        .glassBackground(.canvas)
        .toolbar {
            if isReading {
                ToolbarItem(placement: .navigation) {
                    Button {
                        model.closeConversation()
                    } label: {
                        Label(tr("Zurück", "Back"), systemImage: "chevron.left")
                    }
                    .help(tr("Zurück zur Liste (Esc)", "Back to the list (Esc)"))
                    .accessibilityIdentifier("focus.back")
                }
            }
        }
    }

    private var inbox: some View {
        HStack(spacing: 0) {
            if let mailbox = model.mailbox {
                ThreadListView(mailbox: mailbox, isFocus: true)
            } else {
                ContentUnavailableView(tr("Kein Postfach ausgewählt", "No Mailbox Selected"), systemImage: "tray")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if model.isMultipleSelection, let mailbox = model.mailbox {
                MultiSelectionView(mailbox: mailbox)
                    .frame(width: 340)
            } else if windowSize.width >= 900 {
                FocusDayPanel()
            }
        }
    }

    private var reading: some View {
        HStack(spacing: 0) {
            MailDetailColumn()
                .padding(.leading, 8)
                .onExitCommand { model.closeConversation() }
            if windowSize.width >= 960, let detail = model.threadDetail {
                FocusPersonPanel(detail: detail)
                    .id(detail.threadID)
            }
        }
    }
}

// MARK: - Rail

/// The mailboxes as a slim column of symbols. It can be widened to show the names and
/// the labels; conversations can be dragged onto its entries either way.
struct FocusRail: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @AppStorage("focusRailExpanded") private var isExpanded = false
    @State private var dropTarget: MailboxSelection?
    @State private var showsLabels = false

    /// The account whose mailboxes are shown: the one of the open mailbox.
    private var account: AccountSession? {
        model.selection.flatMap { model.account(id: $0.accountID) } ?? model.accounts.first
    }

    var body: some View {
        VStack(spacing: 6) {
            composeButton
            calendarButton
            Rectangle()
                .fill(Theme.hairline.opacity(0.7))
                .frame(height: 1)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
            if let account {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 2) {
                        ForEach(account.systemItems) { item in
                            entry(item, in: account)
                        }
                        if isExpanded, !account.userItems.isEmpty {
                            Text("Labels")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading, 8)
                                .padding(.top, 10)
                                .padding(.bottom, 2)
                            ForEach(account.userItems) { item in
                                entry(item, in: account)
                            }
                        }
                    }
                }
                if !isExpanded, !account.userItems.isEmpty {
                    labelsButton(account)
                }
            } else {
                Spacer(minLength: 0)
            }
            footer
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .frame(width: isExpanded ? 228 : 62)
        .frame(maxHeight: .infinity)
        .floatingPanel()
        .padding(.leading, 8)
        .padding(.top, 2)
        .padding(.bottom, 10)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("focus.rail")
    }

    // MARK: Entries

    private func open(_ selection: MailboxSelection) {
        // Also from an open conversation: the list of that mailbox is what one asked for.
        model.closeConversation()
        model.select(selection)
    }

    private func tint(for item: SidebarItem) -> Color {
        if let hex = item.colorHex { return Theme.labelColor(hex: hex) }
        return Theme.folderColor(item.id)
    }

    private func tile(_ systemImage: String, color: Color) -> some View {
        Image(systemName: systemImage)
            .symbolVariant(.fill)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 26, height: 26)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(color)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(LinearGradient(colors: [.white.opacity(0.3), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                    )
            )
    }

    private func badge(_ count: Int) -> some View {
        Text(count > 99 ? "99+" : "\(count)")
            .font(.system(size: 9, weight: .bold).monospacedDigit())
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .frame(minWidth: 15, minHeight: 15)
            .background(Capsule().fill(Theme.accent))
    }

    private func entry(_ item: SidebarItem, in account: AccountSession) -> some View {
        let selection = MailboxSelection(accountID: account.id, labelID: item.id)
        let isSelected = model.selection == selection
        let isDropTarget = dropTarget == selection
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        return Button {
            open(selection)
        } label: {
            HStack(spacing: 9) {
                tile(item.systemImage, color: tint(for: item))
                    .overlay(alignment: .topTrailing) {
                        if !isExpanded, item.unread > 0 {
                            badge(item.unread).offset(x: 8, y: -6)
                        }
                    }
                if isExpanded {
                    Text(item.title)
                        .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if item.unread > 0 {
                        Text("\(item.unread)")
                            .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.leading, isExpanded ? 6 + CGFloat(item.indent) * 12 : 0)
            .padding(.trailing, isExpanded ? 8 : 0)
            .frame(maxWidth: .infinity, alignment: isExpanded ? .leading : .center)
            .frame(height: 38)
            .background(shape.fill(isDropTarget ? Theme.accent.opacity(0.22) : isSelected ? Theme.selection : Color.clear))
            .overlay(shape.strokeBorder(Theme.accent.opacity(isDropTarget ? 0.9 : 0), lineWidth: 1.5))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .help(item.title)
        .accessibilityLabel(item.title)
        .accessibilityValue(item.unread > 0 ? "\(item.unread)" : "")
        .accessibilityIdentifier("sidebar.\(item.id)")
        // Conversations dragged from the list are filed here.
        .dropDestination(for: String.self) { items, _ in
            guard let payload = items.lazy.compactMap(ThreadDrag.init(text:)).first else { return false }
            return model.drop(payload, onto: selection)
        } isTargeted: { targeted in
            if targeted, model.dropAction(onto: selection) != nil {
                dropTarget = selection
            } else if dropTarget == selection {
                dropTarget = nil
            }
        }
    }

    /// One row of the rail that is not a mailbox: a symbol, and its name when there is room.
    private func railLabel(_ title: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: 9) {
            tile(systemImage, color: color)
            if isExpanded {
                Text(title)
                    .font(.system(size: 13))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
        }
        .padding(.leading, isExpanded ? 6 : 0)
        .frame(maxWidth: .infinity, alignment: isExpanded ? .leading : .center)
        .frame(height: 38)
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    // MARK: Buttons

    private var composeButton: some View {
        Button {
            openWindow(value: model.newDraft())
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 14, weight: .semibold))
                if isExpanded {
                    Text(tr("Neue E-Mail", "New Message"))
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Theme.accentGradient))
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(tr("Neue E-Mail (⌘N)", "New Message (⌘N)"))
        .accessibilityLabel(tr("Neue E-Mail", "New Message"))
        .accessibilityIdentifier("compose")
    }

    private var calendarButton: some View {
        Button {
            model.show(.calendar)
        } label: {
            railLabel(tr("Kalender", "Calendar"), systemImage: "calendar", color: Theme.accent)
        }
        .buttonStyle(.plain)
        .help(tr("Kalender (⌘2)", "Calendar (⌘2)"))
        .accessibilityLabel(tr("Kalender", "Calendar"))
        .accessibilityIdentifier("section.calendar")
    }

    /// The labels, as a list that opens next to the slim rail.
    private func labelsButton(_ account: AccountSession) -> some View {
        Button {
            showsLabels.toggle()
        } label: {
            railLabel("Labels", systemImage: "tag", color: Theme.neutralTint)
        }
        .buttonStyle(.plain)
        .help("Labels")
        .accessibilityLabel("Labels")
        .accessibilityIdentifier("rail.labels")
        .popover(isPresented: $showsLabels, arrowEdge: .trailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(account.userItems) { item in
                        Button {
                            showsLabels = false
                            open(MailboxSelection(accountID: account.id, labelID: item.id))
                        } label: {
                            HStack(spacing: 9) {
                                tile(item.systemImage, color: tint(for: item))
                                Text(item.title)
                                    .font(.system(size: 13))
                                    .lineLimit(1)
                                Spacer(minLength: 8)
                                if item.unread > 0 {
                                    Text("\(item.unread)")
                                        .font(.system(size: 10.5, weight: .bold).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.leading, 6 + CGFloat(item.indent) * 12)
                            .padding(.trailing, 8)
                            .frame(height: 34)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("rail.label.\(item.id)")
                    }
                }
                .padding(8)
            }
            .frame(width: 250)
            .frame(maxHeight: 420)
        }
    }

    private var footer: some View {
        let layout = isExpanded ? AnyLayout(HStackLayout(spacing: 6)) : AnyLayout(VStackLayout(spacing: 6))
        return layout {
            if let account {
                accountMenu(account)
            }
            if isExpanded {
                Spacer(minLength: 0)
            }
            SettingsLink {
                Image(systemName: "gearshape")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .help(tr("Einstellungen", "Settings"))
            .accessibilityLabel(tr("Einstellungen", "Settings"))
            Button {
                withAnimation(.snappy(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .help(isExpanded ? tr("Leiste schmal machen", "Make the rail slim") : tr("Namen und Labels zeigen", "Show names and labels"))
            .accessibilityLabel(tr("Leiste umschalten", "Toggle rail"))
            .accessibilityIdentifier("rail.expand")
        }
        .padding(.top, 4)
    }

    private func accountMenu(_ account: AccountSession) -> some View {
        Menu {
            ForEach(model.accounts) { other in
                Button(other.displayName ?? other.email) {
                    open(MailboxSelection(accountID: other.id, labelID: SystemLabel.inbox))
                }
            }
            Divider()
            if account.needsReauth {
                Button(tr("Erneut anmelden", "Sign In Again")) {
                    Task { await model.signIn(loginHint: account.email) }
                }
            }
            Button(tr("Konto hinzufügen …", "Add Account…")) {
                Task { await model.signIn() }
            }
        } label: {
            AvatarView(name: account.displayName ?? account.email, size: 28)
                .overlay(alignment: .topTrailing) {
                    if account.needsReauth {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.orange)
                            .offset(x: 4, y: -4)
                    }
                }
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(account.needsReauth ? tr("Konto – erneut anmelden nötig", "Account – sign-in needed") : tr("Konto", "Account"))
        .accessibilityLabel(tr("Konto", "Account"))
        .accessibilityIdentifier("rail.account")
    }
}

// MARK: - The day

/// "Your day" next to the inbox: the date, what is unread and today's events.
struct FocusDayPanel: View {
    @Environment(AppModel.self) private var model

    private struct Entry: Identifiable {
        let account: AccountSession
        let event: CalendarEvent
        var id: String { "\(account.id)|\(event.key)" }
    }

    private var hasCalendar: Bool {
        model.accounts.contains { $0.calendar.access == .granted }
    }

    private var entries: [Entry] {
        model.accounts
            .filter { $0.calendar.access == .granted }
            .flatMap { account in account.calendar.upcomingToday.map { Entry(account: account, event: $0) } }
            .sorted { lhs, rhs in
                if lhs.event.isAllDay != rhs.event.isAllDay { return lhs.event.isAllDay }
                return (lhs.event.startDate ?? .distantPast) < (rhs.event.startDate ?? .distantPast)
            }
    }

    var body: some View {
        let items = entries
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 1) {
                Text(tr("Dein Tag", "Your Day"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Text(Date().formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 24, weight: .bold))
                    .tracking(-0.3)
                Text(Date().formatted(.dateTime.day().month(.wide)))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                figure(model.totalInboxUnread, caption: tr("ungelesen", "unread"))
                if hasCalendar {
                    figure(items.count, caption: items.count == 1 ? tr("Termin", "event") : tr("Termine", "events"))
                }
            }

            if hasCalendar {
                VStack(alignment: .leading, spacing: 6) {
                    Text(tr("Heute", "Today"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    if items.isEmpty {
                        Text(tr("Keine weiteren Termine", "No more events"))
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 4)
                    }
                    ForEach(items.prefix(6)) { entry in
                        eventButton(entry)
                    }
                    if items.count > 6 {
                        Text(tr("+ \(items.count - 6) weitere", "+ \(items.count - 6) more"))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                if model.isRefreshing {
                    ProgressView().controlSize(.mini)
                }
                Text(fetchStatus)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .accessibilityIdentifier("sidebar.lastRefresh")
                Spacer(minLength: 4)
                Button(tr("Kalender öffnen", "Open Calendar")) { model.show(.calendar) }
                    .buttonStyle(.link)
                    .font(.system(size: 11.5))
            }
        }
        .padding(18)
        .frame(width: 286)
        .frame(maxHeight: .infinity, alignment: .top)
        .floatingPanel()
        .padding(.trailing, 8)
        .padding(.top, 2)
        .padding(.bottom, 10)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("focus.day")
    }

    private func figure(_ value: Int, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(value)")
                .font(.system(size: 22, weight: .bold).monospacedDigit())
                .foregroundStyle(value > 0 ? Theme.accent : Color.secondary)
            Text(caption)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.tint))
    }

    private func eventButton(_ entry: Entry) -> some View {
        Button {
            model.showCalendar(accountID: entry.account.id, day: Date(), eventID: entry.event.key)
        } label: {
            HStack(spacing: 9) {
                Capsule()
                    .fill(entry.account.calendar.color(for: entry.event))
                    .frame(width: 4, height: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(CalendarFormat.title(entry.event))
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    Text(CalendarFormat.timeRange(entry.event))
                        .font(.system(size: 11).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.tint))
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(tr("Im Kalender zeigen", "Show in Calendar"))
    }

    private var fetchStatus: String {
        if model.isRefreshing { return tr("Wird abgerufen …", "Fetching…") }
        guard let date = model.lastRefresh else { return "" }
        let time = date.formatted(date: .omitted, time: .shortened)
        return tr("Abgerufen \(time)", "Fetched \(time)")
    }
}

// MARK: - The person

/// Next to an open conversation: who one is writing with, what else there is from them
/// and the next event with them.
struct FocusPersonPanel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    let detail: ThreadDetailModel
    @State private var recent: [ThreadSummary] = []
    @State private var nextEvent: CalendarEvent?
    @State private var isLoading = false

    /// The other side of the conversation: who wrote last, oneself aside.
    private var person: EmailAddress? {
        let own = Set(detail.account.ownAddresses.map { $0.lowercased() })
        let senders = detail.messages.compactMap { $0.message.from }
        return senders.last { !own.contains($0.address.lowercased()) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let person {
                header(person)
                actions(person)
                if let nextEvent {
                    section(tr("Nächster Termin", "Next Event")) {
                        eventButton(nextEvent)
                    }
                }
                section(tr("Zuletzt", "Recently")) {
                    if recent.isEmpty {
                        Text(isLoading ? tr("Wird geladen …", "Loading…") : tr("Keine weiteren Konversationen", "No other conversations"))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(recent) { thread in
                        recentButton(thread)
                    }
                }
            } else {
                Text(tr("Diese Konversation enthält nur eigene Nachrichten.", "This conversation only holds your own messages."))
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(width: 280)
        .frame(maxHeight: .infinity, alignment: .top)
        .floatingPanel()
        .padding(.trailing, 8)
        .padding(.top, 2)
        .padding(.bottom, 10)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("focus.person")
        .task(id: person?.address) {
            await load()
        }
    }

    private func header(_ person: EmailAddress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            AvatarView(name: person.name ?? person.address, email: person.address, size: 56)
            VStack(alignment: .leading, spacing: 1) {
                Text(person.name ?? person.address)
                    .font(.system(size: 17, weight: .bold))
                    .lineLimit(2)
                    .accessibilityIdentifier("focus.person.name")
                if person.name != nil {
                    Text(person.address)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private func actions(_ person: EmailAddress) -> some View {
        HStack(spacing: 8) {
            GlassCapsuleButton(title: tr("Schreiben", "Write"), systemImage: "square.and.pencil") {
                openWindow(value: model.newDraft(to: person.address))
            }
            .accessibilityIdentifier("focus.person.write")
            GlassCapsuleButton(title: tr("Alle E-Mails", "All Email"), systemImage: "magnifyingglass") {
                model.search(person.address)
            }
            .accessibilityIdentifier("focus.person.search")
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            content()
        }
    }

    private func recentButton(_ thread: ThreadSummary) -> some View {
        Button {
            model.openConversation(thread.id)
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(thread.subject.isEmpty ? tr("(kein Betreff)", "(no subject)") : thread.subject)
                        .font(.system(size: 12.5, weight: thread.isUnread ? .bold : .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(Formatting.listDate(thread.date))
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Text(thread.snippet)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.tint))
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("focus.person.thread.\(thread.id)")
    }

    private func eventButton(_ event: CalendarEvent) -> some View {
        Button {
            model.showCalendar(accountID: detail.account.id, day: event.startDate ?? Date(), eventID: event.key)
        } label: {
            HStack(spacing: 9) {
                Capsule()
                    .fill(detail.account.calendar.color(for: event))
                    .frame(width: 4, height: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(CalendarFormat.title(event))
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                    Text(eventTime(event))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Theme.tint))
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(tr("Im Kalender zeigen", "Show in Calendar"))
    }

    private func eventTime(_ event: CalendarEvent) -> String {
        guard let start = event.startDate else { return "" }
        let day = start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return event.isAllDay ? day : "\(day), \(CalendarFormat.timeRange(event))"
    }

    /// Other conversations with the person, and the next event they take part in (two weeks ahead).
    private func load() async {
        recent = []
        nextEvent = nil
        guard let address = person?.address, !address.isEmpty else { return }
        let account = detail.account
        isLoading = true
        defer { isLoading = false }
        if let list = try? await account.client.listThreads(query: address, maxResults: 8),
           let summaries = try? await account.summaries(for: list.threads ?? []) {
            guard !Task.isCancelled else { return }
            recent = Array(summaries.filter { $0.id != detail.threadID }.prefix(5))
        }
        guard account.calendar.access == .granted else { return }
        let now = Date()
        await account.calendar.ensureLoaded(DateInterval(start: now, duration: 14 * 86_400))
        guard !Task.isCancelled else { return }
        let lowered = address.lowercased()
        nextEvent = account.calendar.events(from: now, to: now.addingTimeInterval(14 * 86_400))
            .filter { event in
                (event.startDate ?? .distantPast) > now
                    && (event.attendees ?? []).contains { $0.email?.lowercased() == lowered }
            }
            .min { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }
    }
}
