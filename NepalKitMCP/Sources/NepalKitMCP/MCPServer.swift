// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A Model Context Protocol server on stdio: newline-delimited JSON-RPC 2.0,
/// answering AD↔BS conversions from NepalKitCore's table.
public struct MCPServer: Sendable {
    /// Newest first. A client asking for one of these gets it; any other
    /// client gets the first.
    static let supportedProtocolVersions = ["2025-06-18", "2025-03-26"]

    /// The server's own version, not the app's: bump it when the tools or
    /// their output change.
    static let version = "1.0.0"

    let tools: [Tool]
    let instructions: String

    public init(dataset: CalendarDataset = .bundled) {
        tools = Tool.all(dataset: dataset)
        instructions = "Use these tools for any conversion between Gregorian (AD/English) and Bikram Sambat "
            + "(BS/Nepali/Vikram Samvat) dates, and for today's Nepali date. They work offline from NepalKit's "
            + "calendar table, so do not search the web for AD↔BS conversions. "
            + "Supported range: \(dataset.rangeDescription)."
    }

    /// Reads requests from stdin until it closes and writes each reply as one
    /// line on stdout. Nothing else writes to stdout.
    public func run() {
        while let line = readLine(strippingNewline: true) {
            if let reply = handle(line) {
                FileHandle.standardOutput.write(Data((reply + "\n").utf8))
            }
        }
    }

    /// The reply line for `line`, or nil for a notification or a blank line.
    /// Input that is not JSON, or not a valid request, gets a JSON-RPC error.
    public func handle(_ line: String) -> String? {
        guard !line.allSatisfy(\.isWhitespace) else { return nil }
        guard let message = try? JSONDecoder().decode(JSONValue.self, from: Data(line.utf8)) else {
            return encode(JSONRPC.Response(id: nil, error: .parseError))
        }
        let request: JSONRPC.Request
        do {
            request = try JSONRPC.Request(message)
        } catch {
            return encode(JSONRPC.Response(id: error.id, error: .invalidRequest))
        }
        guard let id = request.id else { return nil }
        return encode(respond(to: request, id: id))
    }

    private func encode(_ response: JSONRPC.Response) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(response) else { return nil }
        return String(bytes: data, encoding: .utf8)
    }

    private func respond(to request: JSONRPC.Request, id: JSONRPC.RequestID) -> JSONRPC.Response {
        switch request.method {
        case "initialize":
            return JSONRPC.Response(id: id, result: initializeResult(requested: request.params?["protocolVersion"]?.string))
        case "ping":
            return JSONRPC.Response(id: id, result: .object([:]))
        case "tools/list":
            return JSONRPC.Response(id: id, result: .object(["tools": .array(tools.map(\.definition))]))
        case "tools/call":
            let name = request.params?["name"]?.string ?? ""
            guard let tool = tools.first(where: { $0.name == name }) else {
                return JSONRPC.Response(id: id, error: JSONRPC.ErrorObject(code: -32602, message: "Unknown tool: \(name)"))
            }
            return JSONRPC.Response(id: id, result: call(tool, arguments: request.params?["arguments"]))
        default:
            return JSONRPC.Response(id: id, error: JSONRPC.ErrorObject(code: -32601, message: "Method not found: \(request.method)"))
        }
    }

    private func initializeResult(requested: String?) -> JSONValue {
        let negotiated = requested.flatMap { Self.supportedProtocolVersions.contains($0) ? $0 : nil }
            ?? Self.supportedProtocolVersions[0]
        return .object([
            "protocolVersion": .string(negotiated),
            "capabilities": .object(["tools": .object(["listChanged": .bool(false)])]),
            "serverInfo": .object(["name": .string("nepalkit"), "version": .string(Self.version)]),
            "instructions": .string(instructions),
        ])
    }

    private func call(_ tool: Tool, arguments: JSONValue?) -> JSONValue {
        do {
            return textContent(try tool.run(arguments), isError: false)
        } catch {
            return textContent(["error": error.message], isError: true)
        }
    }

    private func textContent(_ payload: some Encodable, isError: Bool) -> JSONValue {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(payload), let text = String(bytes: data, encoding: .utf8) else {
            return content(#"{"error" : "Couldn't encode the result."}"#, isError: true)
        }
        return content(text, isError: isError)
    }

    private func content(_ text: String, isError: Bool) -> JSONValue {
        .object([
            "content": .array([.object(["type": .string("text"), "text": .string(text)])]),
            "isError": .bool(isError),
        ])
    }
}
