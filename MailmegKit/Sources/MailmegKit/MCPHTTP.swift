import Foundation

/// A parsed HTTP/1.1 request, as far as the local assistant server needs it.
public struct LocalHTTPRequest: Sendable, Equatable {
    public var method: String
    /// Path without the query.
    public var path: String
    /// Header names in lower case.
    public var headers: [String: String]
    public var body: Data

    public enum ParseResult: Sendable, Equatable {
        /// More bytes are needed.
        case incomplete
        case invalid
        case complete(LocalHTTPRequest)
    }

    /// Largest request the server reads (a tool call with a long message fits many times over).
    public static let maximumSize = 8 * 1024 * 1024

    public static func parse(_ data: Data) -> ParseResult {
        let separator = Data("\r\n\r\n".utf8)
        guard let headerEnd = data.range(of: separator) else {
            return data.count > 64 * 1024 ? .invalid : .incomplete
        }
        guard let head = String(data: data[data.startIndex..<headerEnd.lowerBound], encoding: .utf8) else { return .invalid }
        var lines = head.components(separatedBy: "\r\n")
        let requestLine = lines.removeFirst().split(separator: " ")
        guard requestLine.count == 3, requestLine[2].hasPrefix("HTTP/1.") else { return .invalid }
        var headers: [String: String] = [:]
        for line in lines where !line.isEmpty {
            guard let colon = line.firstIndex(of: ":") else { return .invalid }
            let name = line[line.startIndex..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            headers[name] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        if headers["transfer-encoding"] != nil { return .invalid }
        var length = 0
        if let value = headers["content-length"] {
            guard let parsed = Int(value), parsed >= 0, parsed <= maximumSize else { return .invalid }
            length = parsed
        }
        let bodyStart = headerEnd.upperBound
        guard data.endIndex - bodyStart >= length else { return .incomplete }
        let target = String(requestLine[1])
        let path = target.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? target
        return .complete(LocalHTTPRequest(
            method: String(requestLine[0]).uppercased(),
            path: path,
            headers: headers,
            body: Data(data[bodyStart..<(bodyStart + length)])
        ))
    }
}

public struct LocalHTTPResponse: Sendable, Equatable {
    public var status: Int
    public var headers: [String: String]
    public var body: Data

    public init(status: Int, headers: [String: String] = [:], body: Data = Data()) {
        self.status = status
        self.headers = headers
        self.body = body
    }

    static func json(_ status: Int, _ value: JSONValue) -> LocalHTTPResponse {
        LocalHTTPResponse(status: status, headers: ["Content-Type": "application/json"], body: Data(value.text().utf8))
    }

    private static let reasons = [200: "OK", 202: "Accepted", 400: "Bad Request", 401: "Unauthorized", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 413: "Payload Too Large"]

    /// The response as bytes; the connection is closed after it.
    public func serialized() -> Data {
        var head = "HTTP/1.1 \(status) \(Self.reasons[status] ?? "Status")\r\n"
        var all = headers
        all["Content-Length"] = String(body.count)
        all["Connection"] = "close"
        for (name, value) in all.sorted(by: { $0.key < $1.key }) {
            head += "\(name): \(value)\r\n"
        }
        head += "\r\n"
        var data = Data(head.utf8)
        data.append(body)
        return data
    }
}

/// The Model Context Protocol over HTTP ("streamable HTTP", answered with plain JSON), for a
/// server that only listens on this Mac. Every request needs the secret token, and requests
/// from web pages are refused.
public struct MCPHTTPHandler: Sendable {
    public static let path = "/mcp"

    public let server: MCPServer
    public let token: String

    public init(server: MCPServer, token: String) {
        self.server = server
        self.token = token
    }

    public func respond(to request: LocalHTTPRequest) async -> LocalHTTPResponse {
        // A browser sends Origin; nothing but local tools should talk to this server
        // (protection against web pages reaching localhost).
        if let origin = request.headers["origin"], !Self.isLocal(origin: origin) {
            return .json(403, ["error": "Requests from web pages are not accepted."])
        }
        if let host = request.headers["host"], !Self.isLocal(host: host) {
            return .json(403, ["error": "Unexpected host."])
        }
        guard request.path == Self.path else {
            return .json(404, ["error": "Not found. The MCP endpoint is /mcp."])
        }
        guard !token.isEmpty, Self.bearer(request.headers["authorization"]) == token else {
            return LocalHTTPResponse(
                status: 401,
                headers: ["Content-Type": "application/json", "WWW-Authenticate": "Bearer"],
                body: Data(#"{"error":"Missing or wrong token. Copy the connection details from MailMeG's settings again."}"#.utf8)
            )
        }
        guard request.method == "POST" else {
            // No server-initiated stream and no sessions: only POST.
            return LocalHTTPResponse(status: 405, headers: ["Allow": "POST"])
        }
        guard let answer = await server.handle(request.body) else {
            return LocalHTTPResponse(status: 202)
        }
        return LocalHTTPResponse(status: 200, headers: ["Content-Type": "application/json"], body: answer)
    }

    static func bearer(_ header: String?) -> String? {
        guard let header else { return nil }
        let parts = header.split(separator: " ", maxSplits: 1).map(String.init)
        guard parts.count == 2, parts[0].lowercased() == "bearer" else { return nil }
        return parts[1].trimmingCharacters(in: .whitespaces)
    }

    static func isLocal(host: String) -> Bool {
        var name = host.lowercased()
        if name.hasPrefix("[") {
            // [::1]:port
            name = String(name.dropFirst().prefix { $0 != "]" })
        } else if let colon = name.lastIndex(of: ":") {
            name = String(name[name.startIndex..<colon])
        }
        return ["127.0.0.1", "localhost", "::1"].contains(name)
    }

    static func isLocal(origin: String) -> Bool {
        guard let url = URL(string: origin), let host = url.host else { return false }
        return ["127.0.0.1", "localhost", "::1"].contains(host.lowercased())
    }

    /// A new secret for the connection.
    public static func makeToken() -> String {
        var generator = SystemRandomNumberGenerator()
        let alphabet = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        return String((0..<40).map { _ in alphabet[Int(generator.next() % UInt64(alphabet.count))] })
    }
}
