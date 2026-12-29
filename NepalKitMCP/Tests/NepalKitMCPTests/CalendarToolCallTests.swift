// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKitMCP

struct CalendarToolCallTests {
    private let server = MCPServer(dataset: .v2) { Date(timeIntervalSince1970: 1_797_400_000) }

    private func call(_ name: String, _ arguments: String) throws -> (text: String, isError: Bool) {
        let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"\#(name)","arguments":\#(arguments)}}"#
        let reply = try #require(server.handle(line))
        let message = try #require(JSONSerialization.jsonObject(with: Data(reply.utf8)) as? [String: Any])
        let result = try #require(message["result"] as? [String: Any])
        let content = try #require(result["content"] as? [[String: Any]])
        return (try #require(content.first?["text"] as? String), try #require(result["isError"] as? Bool))
    }

    private func object(_ text: String) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
    }

    @Test func datesAddAndCount() throws {
        let added = try call("add_days", #"{"date":"2083-09-01","days":30}"#)
        #expect(!added.isError)
        #expect(try object(added.text)["bikramSambatText"] as? String == "1 Magh 2083")
        let between = try call("days_between", #"{"from":"2026-12-16","to":"2027-01-15","calendar":"ad"}"#)
        #expect(try object(between.text)["days"] as? Int == 30)
        #expect(try call("add_days", #"{"date":"2083-09-01"}"#).isError)
        #expect(try call("days_between", #"{"from":"2083-09-01","to":"2083-09-31"}"#).text.contains("30 days"))
        #expect(try call("add_days", #"{"date":"2083-09-01","days":1,"calendar":"lunar"}"#).isError)
    }

    @Test func aMissingDateIsNamed() throws {
        for (arguments, name) in [(#"{"to":"2083-09-01"}"#, "from"), (#"{"from":"2083-09-01"}"#, "to")] {
            let reply = try call("days_between", arguments)
            #expect(reply.isError)
            #expect(try object(reply.text)["error"] as? String == "Missing '\(name)'. Pass it as YYYY-MM-DD.")
        }
    }

    @Test func hugeNumbersAreErrorsNotATrap() throws {
        #expect(try call("add_days", #"{"date":"2083-09-01","days":"9223372036854775807"}"#).isError)
        #expect(try call("add_days", #"{"date":"2083-09-01","days":"-9223372036854775808"}"#).isError)
        #expect(try call("ad_to_bs", #"{"date":"99999999999999999-01-01"}"#).isError)
    }

    @Test func festivalsAndTithis() throws {
        let maghe = try object(try call("festival_date", #"{"name":"Maghe Sankranti"}"#).text)
        #expect(maghe["gregorianText"] as? String == "15 January 2027")
        let nepali = try object(try call("festival_date", #"{"name":"माघे सङ्क्रान्ति"}"#).text)
        #expect(nepali["gregorianText"] as? String == "15 January 2027")
        #expect(try call("festival_date", #"{"name":"Nothing"}"#).isError)
        let upcoming = try #require(JSONSerialization.jsonObject(with: Data(try call("upcoming_festivals", #"{"count":"2"}"#).text.utf8)) as? [Any])
        #expect(upcoming.count == 2)
        let tithi = try object(try call("tithi", #"{"date":"2083-09-01"}"#).text)
        #expect(tithi["tithi"] as? String == "Shukla Saptami")
        let sunrise = try #require(tithi["sunrise"] as? String)
        #expect(sunrise.hasPrefix("2026-12-16T01:") && sunrise.hasSuffix("Z"))
        let next = try #require(JSONSerialization.jsonObject(
            with: Data(try call("next_tithi", #"{"paksha":"shukla","day":15,"count":2}"#).text.utf8)
        ) as? [Any])
        #expect(next.count == 2)
        #expect(try call("next_tithi", #"{"paksha":"waxing","day":15}"#).isError)
    }
}
