// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore
@testable import NepalKitMCP

struct MCPServerTests {
    private let server = MCPServer(dataset: .v2)

    private func reply(_ line: String) throws -> [String: Any] {
        let text = try #require(server.handle(line))
        return try #require(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
    }

    private func initialize(version: String) throws -> [String: Any] {
        let message = try reply(#"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"\#(version)"}}"#)
        return try #require(message["result"] as? [String: Any])
    }

    @Test(arguments: Array(MCPServer.supportedProtocolVersions))
    func initializeAcceptsASupportedVersion(version: String) throws {
        #expect(try initialize(version: version)["protocolVersion"] as? String == version)
    }

    @Test func initializeOffersItsNewestVersionForAnUnknownOne() throws {
        #expect(try initialize(version: "1999-01-01")["protocolVersion"] as? String == MCPServer.latestProtocolVersion)
    }

    @Test func initializeNamesTheServerAndSteersAwayFromWebSearch() throws {
        let result = try initialize(version: "2025-06-18")
        let info = try #require(result["serverInfo"] as? [String: Any])
        #expect(info["name"] as? String == "nepalkit")
        #expect(info["version"] as? String == MCPServer.version)
        #expect((result["instructions"] as? String)?.contains("do not search the web") == true)
    }

    @Test func toolsListNamesEveryTool() throws {
        let result = try #require(try reply(#"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#)["result"] as? [String: Any])
        let tools = try #require(result["tools"] as? [[String: Any]])
        #expect(tools.compactMap { $0["name"] as? String } == [
            "ad_to_bs", "bs_to_ad", "today_bs", "days_between", "add_days", "festival_date", "upcoming_festivals", "tithi", "next_tithi",
        ])
    }

    @Test func aToolCallReturnsTheResultAsText() throws {
        let message = try reply(#"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"bs_to_ad","arguments":{"date":"2083-01-01"}}}"#)
        let result = try #require(message["result"] as? [String: Any])
        #expect(result["isError"] as? Bool == false)
        let content = try #require(result["content"] as? [[String: Any]])
        let text = try #require(content.first?["text"] as? String)
        let decoded = try JSONDecoder().decode(ConversionResult.self, from: Data(text.utf8))
        #expect(decoded.ad.date == "2026-04-14")
    }

    @Test func aToolErrorIsAnErrorResult() throws {
        let message = try reply(#"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"bs_to_ad","arguments":{"date":"2083-01-32"}}}"#)
        let result = try #require(message["result"] as? [String: Any])
        #expect(result["isError"] as? Bool == true)
        let content = try #require(result["content"] as? [[String: Any]])
        let text = try #require(content.first?["text"] as? String)
        #expect(try JSONDecoder().decode([String: String].self, from: Data(text.utf8))
            == ["error": "Baisakh 2083 BS has 31 days; day 32 does not exist."])
    }

    @Test func anUnknownToolIsInvalidParams() throws {
        let message = try reply(#"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"nope"}}"#)
        #expect((message["error"] as? [String: Any])?["code"] as? Int == -32602)
    }

    @Test func anUnknownMethodIsMethodNotFound() throws {
        let message = try reply(#"{"jsonrpc":"2.0","id":3,"method":"resources/list"}"#)
        #expect((message["error"] as? [String: Any])?["code"] as? Int == -32601)
    }

    @Test func pingReturnsAnEmptyResult() throws {
        let message = try reply(#"{"jsonrpc":"2.0","id":3,"method":"ping"}"#)
        #expect((message["result"] as? [String: Any])?.isEmpty == true)
    }

    @Test(arguments: [
        #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#,
        #"{"jsonrpc":"2.0","method":"bogus"}"#,
        "",
        "   ",
    ])
    func notificationsAndBlankLinesGetNoReply(line: String) {
        #expect(server.handle(line) == nil)
    }

    @Test func invalidJSONIsAParseErrorWithANullID() throws {
        let message = try reply("not json")
        #expect((message["error"] as? [String: Any])?["code"] as? Int == -32700)
        #expect(message["id"] is NSNull)
    }

    @Test func aRequestWithoutAMethodIsInvalidAndKeepsItsID() throws {
        let message = try reply(#"{"jsonrpc":"2.0","id":5,"params":{}}"#)
        #expect((message["error"] as? [String: Any])?["code"] as? Int == -32600)
        #expect(message["id"] as? Int == 5)
    }

    @Test(arguments: [
        #"{"jsonrpc":"2.0","id":1.5,"method":"ping"}"#,
        #"{"jsonrpc":"2.0","id":{},"method":"ping"}"#,
        "[1, 2]",
        "42",
    ])
    func anUnreadableRequestIsInvalidWithANullID(line: String) throws {
        let message = try reply(line)
        #expect((message["error"] as? [String: Any])?["code"] as? Int == -32600)
        #expect(message["id"] is NSNull)
    }

    @Test func aStringIDRoundTripsAsAString() throws {
        #expect(try reply(#"{"jsonrpc":"2.0","id":"abc","method":"ping"}"#)["id"] as? String == "abc")
        #expect(try reply(#"{"jsonrpc":"2.0","id":7,"method":"ping"}"#)["id"] as? Int == 7)
    }
}
