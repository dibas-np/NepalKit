// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A Model Context Protocol server that reads newline-delimited JSON-RPC 2.0
/// on stdin and answers AD↔BS conversions from NepalKitCore's table.
public struct MCPServer: Sendable {
    static let latestProtocolVersion = "2025-06-18"
    static let supportedProtocolVersions: Set = [latestProtocolVersion, "2025-03-26"]

    static let version = "1.0.0"

    let tools: [Tool]
    let instructions: String

    public init(dataset: CalendarDataset = .bundled, now: @escaping @Sendable () -> Date = { .now }) {
        tools = Tool.all(dataset: dataset, now: now)
        instructions = "Use these tools for any conversion between Gregorian (AD/English) and Bikram Sambat "
            + "(BS/Nepali/Vikram Samvat) dates, today's Nepali date, date arithmetic, festival and holiday dates, "
            + "and tithis. They work offline from NepalKit's calendar table and astronomy, so do not search the web "
            + "for them. Supported range: \(dataset.rangeDescription)."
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
        do {
            switch try JSONRPC.Message(message) {
            case .request(let request): return encode(respond(to: request))
            case .notification: return nil
            }
        } catch {
            return encode(JSONRPC.Response(id: error.id, error: .invalidRequest))
        }
    }

    private func encode(_ response: JSONRPC.Response) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(response) else { return nil }
        return String(bytes: data, encoding: .utf8)
    }

    private func respond(to request: JSONRPC.Request) -> JSONRPC.Response {
        let id = request.id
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
            ?? Self.latestProtocolVersion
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

    private func textContent(_ payload: any Encodable, isError: Bool) -> JSONValue {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        // Sunrise, sunset and a tithi's end as ISO 8601 instants, not seconds since 2001.
        encoder.dateEncodingStrategy = .iso8601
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
