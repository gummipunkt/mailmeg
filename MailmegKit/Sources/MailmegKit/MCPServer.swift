import Foundation

/// One tool an MCP client (Claude and other assistants) can call.
public struct MCPToolDefinition: Sendable {
    public var name: String
    public var title: String
    public var description: String
    /// JSON Schema of the arguments.
    public var inputSchema: JSONValue
    /// True if the tool only reads.
    public var readOnly: Bool

    public init(name: String, title: String, description: String, inputSchema: JSONValue, readOnly: Bool) {
        self.name = name
        self.title = title
        self.description = description
        self.inputSchema = inputSchema
        self.readOnly = readOnly
    }
}

/// A tool call that could not be carried out; the text goes back to the assistant.
public struct MCPToolError: Error, LocalizedError, Sendable {
    public var message: String

    public init(_ message: String) {
        self.message = message
    }

    public var errorDescription: String? { message }
}

/// What the server offers.
public protocol MCPToolProvider: Sendable {
    func tools() async -> [MCPToolDefinition]
    /// Runs a tool and returns its result as text. Throws `MCPToolError` for anything the
    /// assistant should be told; nil means there is no tool of that name.
    func call(_ name: String, arguments: JSONValue) async throws -> String?
}

/// The Model Context Protocol, reduced to what a tool server needs: JSON-RPC 2.0 messages
/// in, JSON-RPC messages out. The transport (HTTP in the app, stdin and stdout in the
/// bridge) is someone else's business.
public struct MCPServer: Sendable {
    /// Newest first; the client's version is echoed if it is one of these.
    public static let protocolVersions = ["2025-06-18", "2025-03-26", "2024-11-05"]

    public let name: String
    public let title: String
    public let version: String
    public let instructions: String
    public let provider: MCPToolProvider

    public init(name: String, title: String, version: String, instructions: String, provider: MCPToolProvider) {
        self.name = name
        self.title = title
        self.version = version
        self.instructions = instructions
        self.provider = provider
    }

    /// Handles the body of one request: a message or a batch of them. Returns what to send
    /// back, or nil if nothing is (notifications get no answer).
    public func handle(_ data: Data) async -> Data? {
        guard let message = try? JSONDecoder().decode(JSONValue.self, from: data) else {
            return Self.encode(Self.error(id: .null, code: -32700, message: "Parse error"))
        }
        if case .array(let batch) = message {
            var responses: [JSONValue] = []
            for item in batch {
                if let response = await respond(to: item) { responses.append(response) }
            }
            return responses.isEmpty ? nil : Self.encode(.array(responses))
        }
        return await respond(to: message).map(Self.encode)
    }

    /// Answers one message; nil for notifications and for responses sent by the client.
    public func respond(to message: JSONValue) async -> JSONValue? {
        guard case .object = message else {
            return Self.error(id: .null, code: -32600, message: "Invalid request")
        }
        guard let method = message["method"]?.stringValue else {
            // A response to something this server never asks: nothing to do.
            if message["result"] != nil || message["error"] != nil { return nil }
            return Self.error(id: message["id"] ?? .null, code: -32600, message: "Invalid request")
        }
        // Without an id it is a notification: handle, never answer.
        guard let id = message["id"], !id.isNull else { return nil }
        let params = message["params"] ?? .object([:])

        switch method {
        case "initialize":
            let requested = params["protocolVersion"]?.stringValue ?? ""
            let chosen = Self.protocolVersions.contains(requested) ? requested : Self.protocolVersions[0]
            return Self.result(id: id, [
                "protocolVersion": .string(chosen),
                "capabilities": ["tools": ["listChanged": false]],
                "serverInfo": ["name": .string(name), "title": .string(title), "version": .string(version)],
                "instructions": .string(instructions),
            ])
        case "ping":
            return Self.result(id: id, .object([:]))
        case "tools/list":
            let tools = await provider.tools().map { tool -> JSONValue in
                [
                    "name": .string(tool.name),
                    "title": .string(tool.title),
                    "description": .string(tool.description),
                    "inputSchema": tool.inputSchema,
                    "annotations": ["title": .string(tool.title), "readOnlyHint": .bool(tool.readOnly)],
                ]
            }
            return Self.result(id: id, ["tools": .array(tools)])
        case "tools/call":
            guard let toolName = params["name"]?.stringValue else {
                return Self.error(id: id, code: -32602, message: "Missing tool name")
            }
            let arguments = params["arguments"] ?? .object([:])
            do {
                guard let text = try await provider.call(toolName, arguments: arguments) else {
                    return Self.error(id: id, code: -32602, message: "Unknown tool: \(toolName)")
                }
                return Self.result(id: id, ["content": [["type": "text", "text": .string(text)]], "isError": false])
            } catch {
                // Tool failures are results, so the assistant can read them and react.
                let text = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
                return Self.result(id: id, ["content": [["type": "text", "text": .string(text)]], "isError": true])
            }
        case "resources/list":
            return Self.result(id: id, ["resources": []])
        case "resources/templates/list":
            return Self.result(id: id, ["resourceTemplates": []])
        case "prompts/list":
            return Self.result(id: id, ["prompts": []])
        default:
            return Self.error(id: id, code: -32601, message: "Method not found: \(method)")
        }
    }

    // MARK: JSON-RPC

    static func result(id: JSONValue, _ result: JSONValue) -> JSONValue {
        ["jsonrpc": "2.0", "id": id, "result": result]
    }

    static func error(id: JSONValue, code: Int, message: String) -> JSONValue {
        ["jsonrpc": "2.0", "id": id, "error": ["code": .number(Double(code)), "message": .string(message)]]
    }

    static func encode(_ value: JSONValue) -> Data {
        (try? JSONEncoder().encode(value)) ?? Data("{}".utf8)
    }
}
