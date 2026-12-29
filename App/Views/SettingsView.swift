import AppKit
import MailmegKit
import SwiftUI
import UserNotifications

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem { Label(tr("Allgemein", "General"), systemImage: "gearshape") }
            ComposeSettingsView()
                .tabItem { Label(tr("Verfassen", "Composing"), systemImage: "square.and.pencil") }
            FilterSettingsView()
                .tabItem { Label(tr("Filter", "Filters"), systemImage: "line.3.horizontal.decrease.circle") }
            AssistantSettingsView()
                .tabItem { Label(tr("Assistenten", "Assistants"), systemImage: "sparkles") }
            AccountsSettingsView()
                .tabItem { Label(tr("Konten", "Accounts"), systemImage: "person.crop.circle") }
            AboutSettingsView()
                .tabItem { Label(tr("Über", "About"), systemImage: "info.circle") }
        }
        .frame(width: 540)
    }
}

private struct GeneralSettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppSettings.loadRemoteContentKey) private var loadRemoteContent = false
    @AppStorage(AppSettings.notificationsKey) private var notificationsEnabled = true
    @AppStorage(AppSettings.refreshIntervalKey) private var refreshInterval: Double = 60
    @AppStorage(AppSettings.showAvatarsKey) private var showAvatars = true
    @AppStorage(AppSettings.dockBadgeKey) private var dockBadge = true
    @AppStorage(AppSettings.collapseQuotesKey) private var collapseQuotes = true
    @AppStorage(AppSettings.faviconAvatarsKey) private var faviconAvatars = true
    @AppStorage(AppSettings.newestFirstKey) private var newestFirst = true
    @AppStorage(AppSettings.colorMoodKey) private var colorMood = ColorMood.aurora.rawValue
    @AppStorage(AppSettings.appearanceKey) private var appearance = AppSettings.Appearance.system.rawValue
    @AppStorage(AppSettings.windowLayoutKey) private var windowLayout = AppSettings.WindowLayout.focus.rawValue
    @AppStorage(AppSettings.colorIntensityKey) private var colorIntensity = 1.0
    @AppStorage(AppSettings.sheetOpacityKey) private var sheetOpacity = 0.86
    @AppStorage(AppSettings.backdropTransparencyKey) private var backdropTransparency = 0.0
    @AppStorage(AppSettings.swipeLeftKey) private var swipeLeft = AppSettings.SwipeAction.archive.rawValue
    @AppStorage(AppSettings.swipeRightKey) private var swipeRight = AppSettings.SwipeAction.trash.rawValue
    @AppStorage(AppSettings.arrowKeyActionsKey) private var arrowKeyActions = true
    @State private var notificationStatus: UNAuthorizationStatus?

    private var lastRefreshText: String {
        guard let date = model.lastRefresh else { return tr("Noch nicht abgerufen", "Not checked yet") }
        return tr("Zuletzt abgerufen: \(date.formatted(date: .omitted, time: .shortened))", "Last checked: \(date.formatted(date: .omitted, time: .shortened))")
    }

    var body: some View {
        Form {
            Section {
                Picker(tr("Nach neuen E-Mails suchen", "Check for new email"), selection: $refreshInterval) {
                    ForEach(AppSettings.refreshOptions) { option in
                        Text(option.title).tag(option.seconds)
                    }
                }
                .onChange(of: refreshInterval) { model.startPolling() }
                .accessibilityIdentifier("settings.refreshInterval")
                HStack {
                    Text(lastRefreshText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(tr("Jetzt abrufen", "Check Now")) { Task { await model.refreshAll() } }
                        .disabled(model.isRefreshing)
                }
            } header: {
                Text(tr("Abrufen", "Fetching"))
            } footer: {
                Text(tr("„Manuell“ ruft nur ab, wenn du ⇧⌘N drückst oder auf Aktualisieren klickst.", "“Manually” only checks when you press ⇧⌘N or click Refresh."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(tr("Mitteilungen bei neuen E-Mails", "Notify me about new email"), isOn: $notificationsEnabled)
                    .onChange(of: notificationsEnabled) { _, enabled in
                        if enabled { Task { await requestNotifications() } }
                    }
                Toggle(tr("Anzahl ungelesener E-Mails im Dock-Symbol", "Show unread count on the Dock icon"), isOn: $dockBadge)
                    .onChange(of: dockBadge) { model.updateDockBadge() }
                HStack(spacing: 8) {
                    Image(systemName: statusIcon)
                        .foregroundStyle(notificationStatus == .denied ? Color.orange : Color.secondary)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if notificationStatus == .notDetermined {
                        Button(tr("Erlauben …", "Allow…")) { Task { await requestNotifications() } }
                    } else if notificationStatus == .denied {
                        Button(tr("Systemeinstellungen …", "System Settings…")) { MailNotifications.shared.openSystemSettings() }
                    } else {
                        Button(tr("Test-Mitteilung", "Send Test")) { Task { await MailNotifications.shared.sendTest() } }
                    }
                }
            } header: {
                Text(tr("Mitteilungen", "Notifications"))
            } footer: {
                Text(tr("Klick auf eine Mitteilung öffnet die Konversation. Direkt in der Mitteilung kannst du antworten, als gelesen markieren oder archivieren.", "Clicking a notification opens the conversation. You can reply, mark as read or archive right from the notification."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Picker(tr("Reihenfolge der Nachrichten", "Order of messages"), selection: $newestFirst) {
                    Text(tr("Neueste zuerst", "Newest first")).tag(true)
                    Text(tr("Älteste zuerst", "Oldest first")).tag(false)
                }
                .accessibilityIdentifier("settings.order")
                Toggle(tr("Zitierte Nachrichten einklappen", "Collapse quoted messages"), isOn: $collapseQuotes)
                    .accessibilityIdentifier("settings.collapseQuotes")
            } header: {
                Text(tr("Konversationen", "Conversations"))
            } footer: {
                Text(tr("Eingeklappte Zitate lassen sich in jeder E-Mail mit „••• Zitat anzeigen“ aufklappen.", "Collapsed quotes open with “••• Show quoted text” in each email."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Picker(tr("Nach links wischen", "Swipe left"), selection: $swipeLeft) {
                    ForEach(AppSettings.SwipeAction.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .accessibilityIdentifier("settings.swipeLeft")
                Picker(tr("Nach rechts wischen", "Swipe right"), selection: $swipeRight) {
                    ForEach(AppSettings.SwipeAction.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .accessibilityIdentifier("settings.swipeRight")
                Toggle(tr("Auch mit ⌘← und ⌘→ auslösen", "Also trigger with ⌘← and ⌘→"), isOn: $arrowKeyActions)
                    .accessibilityIdentifier("settings.arrowKeys")
            } header: {
                Text(tr("Wischen in der Nachrichtenliste", "Swiping in the message list"))
            } footer: {
                Text(tr(
                    "Mit zwei Fingern auf dem Trackpad über eine E-Mail wischen. Mit der Tastatur: E-Mail(s) auswählen und ⌘← bzw. ⌘→ drücken (⌥ geht ebenfalls). ⌘Z macht die Aktion rückgängig.",
                    "Swipe across an email with two fingers on the trackpad. With the keyboard: select the email(s) and press ⌘← or ⌘→ (⌥ works as well). ⌘Z undoes the action."
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Picker(tr("Fensteraufbau", "Window layout"), selection: $windowLayout) {
                    ForEach(AppSettings.WindowLayout.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .accessibilityIdentifier("settings.windowLayout")
                Picker(tr("Erscheinungsbild", "Appearance"), selection: $appearance) {
                    ForEach(AppSettings.Appearance.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("settings.appearance")
                .onChange(of: appearance) { ContentView.apply(appearance) }
                LabeledContent(tr("Farbstimmung", "Colour mood")) {
                    HStack(spacing: 10) {
                        ForEach(ColorMood.allCases) { mood in
                            MoodSwatch(mood: mood, isSelected: colorMood == mood.rawValue) { colorMood = mood.rawValue }
                        }
                    }
                }
                Slider(value: $colorIntensity, in: 0.4...1.6) {
                    Text(tr("Farbintensität", "Colour intensity"))
                }
                .accessibilityIdentifier("settings.colorIntensity")
                Slider(value: $sheetOpacity, in: 0.5...1.0) {
                    Text(tr("Deckkraft der Flächen", "Opacity of the sheets"))
                }
                .accessibilityIdentifier("settings.sheetOpacity")
                Slider(value: $backdropTransparency, in: 0...0.8) {
                    Text(tr("Hintergrund durchsichtig", "See-through background"))
                } minimumValueLabel: {
                    Text(tr("Aus", "Off")).font(.caption).foregroundStyle(.secondary)
                } maximumValueLabel: {
                    Text("\(Int((min(backdropTransparency, 0.8) / 0.8 * 100).rounded())) %").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                .accessibilityIdentifier("settings.transparency")
                Toggle(tr("Avatare in der Nachrichtenliste", "Show avatars in the message list"), isOn: $showAvatars)
                Toggle(tr("Website-Symbol der Absender-Domain als Profilbild", "Use the sender domain’s website icon as picture"), isOn: $faviconAvatars)
                    .accessibilityIdentifier("settings.favicons")
                Toggle(tr("Externe Inhalte automatisch laden", "Load remote content automatically"), isOn: $loadRemoteContent)
            } header: {
                Text(tr("Darstellung", "Appearance"))
            } footer: {
                Text(tr(
                    "Website-Symbole lädt MailMeG über Googles Favicon-Dienst; private Postfächer wie gmail.com oder web.de behalten die Initialen. Externe Bilder können verraten, wann und wo du eine E-Mail liest.",
                    "MailMeG loads website icons through Google’s favicon service; personal mailboxes such as gmail.com keep the initials. Remote images can reveal when and where you read an email."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .task { notificationStatus = await MailNotifications.shared.authorizationStatus() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { notificationStatus = await MailNotifications.shared.authorizationStatus() }
        }
    }

    private func requestNotifications() async {
        await MailNotifications.shared.requestAuthorization()
        notificationStatus = await MailNotifications.shared.authorizationStatus()
    }

    private var statusIcon: String {
        switch notificationStatus {
        case .denied: return "exclamationmark.triangle.fill"
        case .notDetermined, .none: return "bell"
        default: return "checkmark.circle"
        }
    }

    private var statusText: String {
        switch notificationStatus {
        case .denied:
            return tr("In den macOS-Systemeinstellungen ausgeschaltet", "Turned off in macOS System Settings")
        case .notDetermined:
            return tr("Noch nicht erlaubt", "Not allowed yet")
        case .none:
            return ""
        default:
            return tr("Von macOS erlaubt", "Allowed by macOS")
        }
    }
}

/// One colour mood to pick: a round preview of its backdrop with the name below.
private struct MoodSwatch: View {
    let mood: ColorMood
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                MoodCanvas(mood: mood)
                    .frame(width: 44, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(isSelected ? Theme.accent : Color.primary.opacity(0.15), lineWidth: isSelected ? 2 : 1)
                    )
                Text(mood.title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.primary : Color.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mood.title)
        .accessibilityValue(isSelected ? tr("ausgewählt", "selected") : "")
        .accessibilityIdentifier("settings.mood.\(mood.rawValue)")
    }
}

private struct AccountsSettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var clientID = AppSettings.clientID
    @State private var accountToRemove: AccountSession?

    var body: some View {
        Form {
            Section(tr("Konten", "Accounts")) {
                ForEach(model.accounts) { account in
                    HStack(spacing: 10) {
                        AvatarView(name: account.displayName ?? account.email, size: 28)
                        VStack(alignment: .leading) {
                            Text(account.displayName ?? account.email)
                            if account.displayName != nil {
                                Text(account.email).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if account.needsReauth {
                            Button(tr("Erneut anmelden", "Sign In Again")) { Task { await model.signIn(loginHint: account.email) } }
                        }
                        Button(tr("Entfernen", "Remove"), role: .destructive) { accountToRemove = account }
                    }
                }
                Button(tr("Konto hinzufügen …", "Add Account…")) { Task { await model.signIn() } }
                    .disabled(model.isSigningIn)
            }
            Section {
                TextField(tr("Client-ID", "Client ID"), text: $clientID)
                    .onChange(of: clientID) { _, newValue in AppSettings.clientID = newValue }
            } header: {
                Text(tr("Google-OAuth-Client", "Google OAuth client"))
            } footer: {
                Text(tr("Eine neue Client-ID gilt nur für Konten, die du danach hinzufügst.", "A new client ID only applies to accounts you add afterwards."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            tr("\(accountToRemove?.email ?? "") entfernen?", "Remove \(accountToRemove?.email ?? "")?"),
            isPresented: Binding(get: { accountToRemove != nil }, set: { if !$0 { accountToRemove = nil } })
        ) {
            Button(tr("Konto entfernen", "Remove Account"), role: .destructive) {
                if let account = accountToRemove {
                    Task { await model.remove(account) }
                }
            }
        } message: {
            Text(tr("MailMeG vergisst das Konto und widerruft den Zugriff. Deine E-Mails bleiben in Gmail.", "MailMeG forgets the account and revokes its access. Your email stays in Gmail."))
        }
    }
}

private struct AboutSettingsView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
            Text(AppInfo.name)
                .font(.system(size: 22, weight: .bold))
            Text(AppInfo.versionLine)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)

            Divider().padding(.vertical, 6).frame(width: 260)

            Text(AppInfo.copyright)
                .font(.system(size: 13, weight: .medium))
            VStack(spacing: 4) {
                Text(tr("Kontakt", "Contact"))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Link(AppInfo.websiteLabel, destination: AppInfo.website)
                Link(AppInfo.email, destination: URL(string: "mailto:\(AppInfo.email)")!)
            }
            .font(.system(size: 13))
            .tint(Theme.accent)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
    }
}

private struct ComposeSettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppSettings.replyPositionKey) private var replyPosition = AppSettings.ReplyPosition.above.rawValue
    @AppStorage(AppSettings.signatureEnabledKey) private var signatureEnabled = true
    @AppStorage(AppSettings.signatureInRepliesKey) private var signatureInReplies = true
    @AppStorage(AppSettings.replyInWindowKey) private var replyInWindow = false

    var body: some View {
        Form {
            Section {
                Picker(tr("Antworten öffnen", "Open replies"), selection: $replyInWindow) {
                    Text(tr("Im Hauptfenster unter der Konversation", "In the main window, below the conversation"))
                        .tag(false)
                    Text(tr("In einem eigenen Fenster", "In a window of their own"))
                        .tag(true)
                }
                .pickerStyle(.radioGroup)
                .accessibilityIdentifier("settings.replyPlace")
                Picker(tr("Antwort schreiben", "Write replies"), selection: $replyPosition) {
                    Text(tr("Über dem Zitat (wie Gmail)", "Above the quoted message (like Gmail)"))
                        .tag(AppSettings.ReplyPosition.above.rawValue)
                    Text(tr("Unter dem Zitat", "Below the quoted message"))
                        .tag(AppSettings.ReplyPosition.below.rawValue)
                }
                .pickerStyle(.radioGroup)
            } header: {
                Text(tr("Antworten", "Replies"))
            }

            Section {
                Toggle(tr("Signatur automatisch einfügen", "Insert signature automatically"), isOn: $signatureEnabled)
                Toggle(tr("Auch bei Antworten und Weiterleitungen", "Also in replies and forwards"), isOn: $signatureInReplies)
                    .disabled(!signatureEnabled)
            } header: {
                Text(tr("Signatur", "Signature"))
            } footer: {
                Text(tr(
                    "MailMeG verwendet die Signaturen aus Gmail (Einstellungen → Allgemein → Signatur). Beim Wechsel des Absenders wird die passende Signatur eingesetzt.",
                    "MailMeG uses your Gmail signatures (Settings → General → Signature). Switching the sender inserts the matching signature."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            ForEach(model.accounts) { account in
                SenderSection(account: account)
            }
        }
        .formStyle(.grouped)
    }
}

private struct SenderSection: View {
    let account: AccountSession
    @AppStorage private var defaultSender: String

    init(account: AccountSession) {
        self.account = account
        _defaultSender = AppStorage(wrappedValue: "", AppSettings.defaultSenderKey(for: account.id))
    }

    private var selected: SenderIdentity {
        account.identity(for: defaultSender.isEmpty ? nil : defaultSender)
    }

    var body: some View {
        Section {
            Picker(tr("Standard-Absender", "Default sender"), selection: Binding(
                get: { selected.address },
                set: { defaultSender = $0 }
            )) {
                ForEach(account.identities) { identity in
                    Text(identity.label).tag(identity.address)
                }
            }
            let signature = selected.plainSignature
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("Signatur", "Signature"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(signature.isEmpty ? tr("Keine Signatur in Gmail hinterlegt.", "No signature set up in Gmail.") : signature)
                    .font(.system(size: 12))
                    .foregroundStyle(signature.isEmpty ? .secondary : .primary)
                    .lineLimit(6)
                    .textSelection(.enabled)
            }
        } header: {
            Text(account.email)
        } footer: {
            if account.identities.count == 1 {
                Text(tr(
                    "Weitere Absenderadressen fügst du in Gmail unter Einstellungen → Konten → „Senden als“ hinzu.",
                    "Add more sender addresses in Gmail under Settings → Accounts → “Send mail as”."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }
}
