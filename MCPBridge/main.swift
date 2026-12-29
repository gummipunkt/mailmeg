import Foundation

// mailmeg-mcp: the bridge between assistants that start a program and talk to it over
// standard input and output (Claude Desktop and others) and MailMeG's local server.
//
// Every line on standard input is one JSON-RPC message of the Model Context Protocol; it is
// posted to the app and the answer is written to standard output as one line. The app has
// to be running with "Assistants" switched on in its settings.
//
//   MAILMEG_MCP_TOKEN   the secret shown in MailMeG's settings (required)
//   MAILMEG_MCP_URL     the server's address (default http://127.0.0.1:47821/mcp)

let environment = ProcessInfo.processInfo.environment
let endpoint = URL(string: environment["MAILMEG_MCP_URL"] ?? "") ?? URL(string: "http://127.0.0.1:47821/mcp")!
let token = environment["MAILMEG_MCP_TOKEN"] ?? ""

let configuration = URLSessionConfiguration.ephemeral
configuration.timeoutIntervalForRequest = 120
configuration.connectionProxyDictionary = [:]
let session = URLSession(configuration: configuration)

func log(_ text: String) {
    FileHandle.standardError.write(Data("mailmeg-mcp: \(text)\n".utf8))
}

func emit(_ data: Data) {
    var line = data
    // One message per line: the answer must not contain raw line breaks.
    line.removeAll { $0 == 0x0A || $0 == 0x0D }
    line.append(0x0A)
    FileHandle.standardOutput.write(line)
}

/// The id of a request, as it stood in the message (nil for notifications).
func requestID(of message: Data) -> Any? {
    guard let object = try? JSONSerialization.jsonObject(with: message) as? [String: Any] else { return nil }
    return object["id"]
}

func emitError(for message: Data, _ text: String) {
    guard let id = requestID(of: message), !(id is NSNull) else { return }
    let error: [String: Any] = ["jsonrpc": "2.0", "id": id, "error": ["code": -32000, "message": text]]
    if let data = try? JSONSerialization.data(withJSONObject: error) { emit(data) }
}

/// What came back for one message. Filled in by the network callback, read after it.
final class Outcome: @unchecked Sendable {
    var data: Data?
    var failure: String?
}

/// Posts one message; returns the body to pass on, if any.
func post(_ message: Data) -> Outcome {
    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    request.httpBody = message

    let done = DispatchSemaphore(value: 0)
    let result = Outcome()
    session.dataTask(with: request) { data, response, error in
        defer { done.signal() }
        if let error {
            result.failure = "MailMeG is not reachable (\(error.localizedDescription)). Open MailMeG and switch on Settings → Assistants."
            return
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200: result.data = data
        case 202: break
        case 401: result.failure = "MailMeG refused the token. Copy the connection details from Settings → Assistants again."
        default: result.failure = "MailMeG answered with status \(status)."
        }
    }.resume()
    done.wait()
    return result
}

/// Starts MailMeG in the background if it is not running, once.
var triedLaunching = false
func launchAppOnce() {
    guard !triedLaunching else { return }
    triedLaunching = true
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    process.arguments = ["-g", "-b", "de.mailmeg.app"]
    try? process.run()
    process.waitUntilExit()
    Thread.sleep(forTimeInterval: 3)
}

if token.isEmpty {
    log("MAILMEG_MCP_TOKEN is not set. Copy the configuration from MailMeG's Settings → Assistants.")
}

while let line = readLine(strippingNewline: true) {
    let trimmed = line.trimmingCharacters(in: .whitespaces)
    guard !trimmed.isEmpty else { continue }
    let message = Data(trimmed.utf8)
    var answer = post(message)
    if answer.failure != nil, answer.data == nil, !triedLaunching {
        // Perhaps the app is simply not open yet.
        launchAppOnce()
        answer = post(message)
    }
    if let data = answer.data, !data.isEmpty {
        emit(data)
    } else if let failure = answer.failure {
        log(failure)
        emitError(for: message, failure)
    }
}
