import Foundation
import MailmegKit
import Network
import Observation

/// Lets assistants such as Claude use MailMeG: a small server on this Mac that speaks the
/// Model Context Protocol (MCP) and offers mail and calendar as tools.
///
/// It only listens on the loopback interface (nothing outside this Mac can reach it), needs
/// a secret token for every request, and is off until switched on in Settings. What the
/// tools may do is a setting too.
@MainActor
@Observable
final class AssistantServer {
    nonisolated static let defaultPort = 47821

    enum State: Equatable {
        case off
        case running(port: Int)
        case failed(String)
    }

    private(set) var state: State = .off

    @ObservationIgnored private weak var model: AppModel?
    @ObservationIgnored private var listener: NWListener?
    @ObservationIgnored private let queue = DispatchQueue(label: "de.mailmeg.assistant-server")

    // MARK: Settings

    /// For the UI tests: "port:token:access" in MAILMEG_ASSISTANT switches the server on with
    /// these values, whatever the settings say.
    private static let testSetup: (port: Int, token: String, access: MCPAccess)? = {
        let parts = (ProcessInfo.processInfo.environment["MAILMEG_ASSISTANT"] ?? "").split(separator: ":").map(String.init)
        guard parts.count == 3, let port = Int(parts[0]), let access = MCPAccess(rawValue: parts[2]) else { return nil }
        return (port, parts[1], access)
    }()

    static var isEnabled: Bool { testSetup != nil || UserDefaults.standard.bool(forKey: AppSettings.assistantEnabledKey) }

    static var port: Int {
        if let testSetup { return testSetup.port }
        let stored = UserDefaults.standard.integer(forKey: AppSettings.assistantPortKey)
        return (1024...65_535).contains(stored) ? stored : defaultPort
    }

    static var access: MCPAccess {
        if let testSetup { return testSetup.access }
        return MCPAccess(rawValue: UserDefaults.standard.string(forKey: AppSettings.assistantAccessKey) ?? "") ?? .readOnly
    }

    /// The secret every request has to carry; made on first use.
    static var token: String {
        if let testSetup { return testSetup.token }
        if let stored = UserDefaults.standard.string(forKey: AppSettings.assistantTokenKey), !stored.isEmpty {
            return stored
        }
        let token = MCPHTTPHandler.makeToken()
        UserDefaults.standard.set(token, forKey: AppSettings.assistantTokenKey)
        return token
    }

    static func renewToken() {
        UserDefaults.standard.set(MCPHTTPHandler.makeToken(), forKey: AppSettings.assistantTokenKey)
    }

    static var endpoint: String { "http://127.0.0.1:\(port)\(MCPHTTPHandler.path)" }

    /// The bridge for assistants that start a program instead of opening a connection.
    static var bridgePath: String {
        Bundle.main.url(forAuxiliaryExecutable: "mailmeg-mcp")?.path ?? "/Applications/MailMeG.app/Contents/MacOS/mailmeg-mcp"
    }

    // MARK: Running

    func attach(to model: AppModel) {
        self.model = model
        apply()
    }

    /// Starts, restarts or stops the server to match the settings.
    func apply() {
        stop()
        guard Self.isEnabled else {
            state = .off
            return
        }
        start(port: Self.port, token: Self.token)
    }

    private func stop() {
        listener?.cancel()
        listener = nil
    }

    private func start(port: Int, token: String) {
        guard let endpointPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            state = .failed(tr("Ungültiger Port.", "Invalid port."))
            return
        }
        let toolbox = MailmegToolbox(
            accounts: { [weak self] in await self?.currentAccounts() ?? [] },
            access: { await MainActor.run { AssistantServer.access } }
        )
        let server = MCPServer(
            name: "mailmeg",
            title: "MailMeG",
            version: AppInfo.version,
            instructions: MailmegToolbox.instructions,
            provider: toolbox
        )
        let handler = MCPHTTPHandler(server: server, token: token)

        let parameters = NWParameters.tcp
        // Loopback only: no other machine can connect.
        parameters.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: endpointPort)
        parameters.allowLocalEndpointReuse = true
        do {
            let listener = try NWListener(using: parameters)
            let queue = queue
            listener.newConnectionHandler = { @Sendable connection in
                LocalHTTPConnection(connection: connection, handler: handler).start(on: queue)
            }
            listener.stateUpdateHandler = { @Sendable [weak self] newState in
                let failure: String?
                switch newState {
                case .ready: failure = nil
                case .failed(let error): failure = error.localizedDescription
                default: return
                }
                Task { @MainActor in self?.listenerChanged(failure: failure, port: port) }
            }
            listener.start(queue: queue)
            self.listener = listener
            state = .running(port: port)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    private func listenerChanged(failure: String?, port: Int) {
        guard let failure else {
            state = .running(port: port)
            return
        }
        state = .failed(tr(
            "Der Port \(port) ist nicht frei (\(failure)). Wähle einen anderen.",
            "Port \(port) is not available (\(failure)). Choose another one."
        ))
        listener = nil
    }

    private func currentAccounts() -> [MCPAccount] {
        (model?.accounts ?? []).map { account in
            MCPAccount(email: account.email, gmail: account.client, calendar: account.calendar.client, ownAddresses: account.ownAddresses)
        }
    }
}

/// One connection to the assistant server: reads a request, answers it, closes.
private final class LocalHTTPConnection: @unchecked Sendable {
    private let connection: NWConnection
    private let handler: MCPHTTPHandler
    private var buffer = Data()

    init(connection: NWConnection, handler: MCPHTTPHandler) {
        self.connection = connection
        self.handler = handler
    }

    func start(on queue: DispatchQueue) {
        connection.start(queue: queue)
        receive()
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 256 * 1024) { [self] data, _, isComplete, error in
            if let data { buffer.append(data) }
            switch LocalHTTPRequest.parse(buffer) {
            case .complete(let request):
                let handler = handler
                Task {
                    let response = await handler.respond(to: request)
                    self.send(response)
                }
            case .invalid:
                send(LocalHTTPResponse(status: 400))
            case .incomplete:
                if buffer.count > LocalHTTPRequest.maximumSize {
                    send(LocalHTTPResponse(status: 413))
                } else if isComplete || error != nil {
                    connection.cancel()
                } else {
                    receive()
                }
            }
        }
    }

    private func send(_ response: LocalHTTPResponse) {
        connection.send(content: response.serialized(), completion: .contentProcessed { [connection] _ in
            connection.cancel()
        })
    }
}
