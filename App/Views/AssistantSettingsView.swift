import AppKit
import MailmegKit
import SwiftUI

/// Settings → Assistants: lets Claude and other assistants use mail and calendar through
/// the Model Context Protocol (MCP), and shows how to connect them.
struct AssistantSettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppSettings.assistantEnabledKey) private var isEnabled = false
    @AppStorage(AppSettings.assistantAccessKey) private var access = MCPAccess.readOnly.rawValue
    @AppStorage(AppSettings.assistantPortKey) private var port = AssistantServer.defaultPort
    @AppStorage(AppSettings.assistantTokenKey) private var token = ""
    @State private var copied: String?

    private var server: AssistantServer { model.assistant }

    var body: some View {
        Form {
            Section {
                Toggle(tr("Assistenten dürfen MailMeG verwenden (MCP-Server)", "Assistants may use MailMeG (MCP server)"), isOn: $isEnabled)
                    .accessibilityIdentifier("assistant.enabled")
                    .onChange(of: isEnabled) { server.apply() }
                LabeledContent(tr("Status", "Status")) {
                    Text(statusText)
                        .foregroundStyle(statusColor)
                        .accessibilityIdentifier("assistant.status")
                }
            } footer: {
                Text(tr(
                    "Damit können Claude und andere Programme, die das Model Context Protocol sprechen, deine E-Mails und Termine nutzen. Der Server ist nur auf diesem Mac erreichbar, verlangt ein geheimes Kennwort und läuft, solange MailMeG geöffnet ist.",
                    "This lets Claude and other programs that speak the Model Context Protocol use your email and events. The server can only be reached on this Mac, asks for a secret token and runs while MailMeG is open."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Section {
                Picker(tr("Assistenten dürfen", "Assistants may"), selection: $access) {
                    Text(tr("nur lesen", "only read")).tag(MCPAccess.readOnly.rawValue)
                    Text(tr("lesen, Entwürfe schreiben, Termine anlegen", "read, write drafts, create events")).tag(MCPAccess.drafts.rawValue)
                    Text(tr("alles – auch senden, löschen, einladen", "everything – also send, delete, invite")).tag(MCPAccess.full.rawValue)
                }
                .accessibilityIdentifier("assistant.access")
            } footer: {
                Text(accessHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if isEnabled {
                Section {
                    snippet(
                        title: "Claude Code",
                        hint: tr("Im Terminal ausführen:", "Run in the terminal:"),
                        text: claudeCodeCommand,
                        identifier: "assistant.copy.claudeCode"
                    )
                    snippet(
                        title: "Claude Desktop",
                        hint: tr(
                            "In claude_desktop_config.json unter „mcpServers“ eintragen (Einstellungen → Entwickler → Konfiguration bearbeiten), dann Claude neu starten:",
                            "Add under “mcpServers” in claude_desktop_config.json (Settings → Developer → Edit Config), then restart Claude:"
                        ),
                        text: claudeDesktopConfig,
                        identifier: "assistant.copy.claudeDesktop"
                    )
                    snippet(
                        title: tr("Andere Programme", "Other programs"),
                        hint: tr("Adresse (streamable HTTP) und Kopfzeile:", "Address (streamable HTTP) and header:"),
                        text: "\(AssistantServer.endpoint)\nAuthorization: Bearer \(currentToken)",
                        identifier: "assistant.copy.other"
                    )
                } header: {
                    Text(tr("Verbinden", "Connecting"))
                }

                Section {
                    LabeledContent(tr("Port", "Port")) {
                        TextField("", value: $port, format: .number.grouping(.never))
                            .frame(width: 80)
                            .multilineTextAlignment(.trailing)
                            .onSubmit { server.apply() }
                    }
                    Button(tr("Neues Kennwort erzeugen", "Create a New Token")) {
                        AssistantServer.renewToken()
                        server.apply()
                    }
                } footer: {
                    Text(tr(
                        "Nach einem neuen Kennwort oder Port müssen die Programme oben neu verbunden werden.",
                        "After a new token or port the programs above have to be connected again."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(minHeight: 420)
        .onAppear {
            // Makes the token on first use, so the texts below show it.
            if isEnabled, token.isEmpty { token = AssistantServer.token }
        }
        .onChange(of: isEnabled) {
            if isEnabled, token.isEmpty { token = AssistantServer.token }
        }
    }

    private var currentToken: String { token.isEmpty ? AssistantServer.token : token }

    private var statusText: String {
        switch server.state {
        case .off: return tr("Aus", "Off")
        case .running(let port): return tr("Läuft auf diesem Mac, Port \(port)", "Running on this Mac, port \(port)")
        case .failed(let message): return message
        }
    }

    private var statusColor: Color {
        switch server.state {
        case .off: return .secondary
        case .running: return Color(hex: "#1E9A57")
        case .failed: return .red
        }
    }

    private var accessHint: String {
        switch MCPAccess(rawValue: access) ?? .readOnly {
        case .readOnly:
            return tr("E-Mails suchen und lesen, Kalender ansehen. Nichts wird verändert.", "Search and read email, look at calendars. Nothing is changed.")
        case .drafts:
            return tr(
                "Zusätzlich: Entwürfe in Gmail ablegen (gesendet wird nichts) und Termine anlegen (ohne Einladungs-E-Mails).",
                "In addition: save drafts in Gmail (nothing is sent) and create events (without invitation emails)."
            )
        case .full:
            return tr(
                "Zusätzlich: E-Mails senden, Konversationen archivieren, löschen und labeln, Einladungen beantworten und verschicken, Termine löschen. Der Assistent handelt dann in deinem Namen.",
                "In addition: send email, archive, delete and label conversations, answer and send invitations, delete events. The assistant then acts in your name."
            )
        }
    }

    private var claudeCodeCommand: String {
        "claude mcp add --transport http mailmeg \(AssistantServer.endpoint) --header \"Authorization: Bearer \(currentToken)\""
    }

    private var claudeDesktopConfig: String {
        """
        "mailmeg": {
          "command": "\(AssistantServer.bridgePath)",
          "env": {
            "MAILMEG_MCP_URL": "\(AssistantServer.endpoint)",
            "MAILMEG_MCP_TOKEN": "\(currentToken)"
          }
        }
        """
    }

    private func snippet(title: String, hint: String, text: String, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Button(copied == identifier ? tr("Kopiert", "Copied") : tr("Kopieren", "Copy")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    copied = identifier
                }
                .controlSize(.small)
                .accessibilityIdentifier(identifier)
            }
            Text(hint)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(text)
                .font(.system(size: 11, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(Theme.tint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(.vertical, 2)
    }
}
