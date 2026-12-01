// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// A tool the server offers, as `tools/list` describes it and `tools/call`
/// runs it.
struct Tool: Sendable {
    let name: String
    let description: String
    let inputSchema: JSONValue
    let run: @Sendable (_ arguments: JSONValue?) throws(ToolError) -> ConversionResult

    var definition: JSONValue {
        .object([
            "name": .string(name),
            "description": .string(description),
            "inputSchema": inputSchema,
        ])
    }

    /// "2083 BS only", "2083 and 2084 BS", or "no year yet".
    static func describeYears(_ years: Set<Int>) -> String {
        let sorted = years.sorted().map(String.init)
        switch sorted.count {
        case 0: return "no year yet"
        case 1: return "\(sorted[0]) BS only"
        default: return "\(sorted.dropLast().joined(separator: ", ")) and \(sorted[sorted.count - 1]) BS"
        }
    }

    static func all(dataset: CalendarDataset) -> [Tool] {
        let range = dataset.rangeDescription
        let observanceYears = describeYears(FestivalCalendar.panchanga.years.union(PublicHolidayCalendar.gazette.years))
        let dateSchema = JSONValue.object([
            "type": .string("object"),
            "properties": .object([
                "date": .object(["type": .string("string"), "description": .string("Date as YYYY-MM-DD")]),
            ]),
            "required": .array([.string("date")]),
        ])
        return [
            Tool(
                name: "ad_to_bs",
                description: "Convert a Gregorian (AD/English) date to Bikram Sambat (BS/Nepali). "
                    + "Input YYYY-MM-DD in AD. Returns the BS date, Nepali and transliterated month names, weekday, "
                    + "and festivals/public holidays for \(observanceYears). Offline; supported range \(range).",
                inputSchema: dateSchema
            ) { arguments throws(ToolError) in
                try DateTools.adToBS(arguments?["date"]?.string, dataset: dataset)
            },
            Tool(
                name: "bs_to_ad",
                description: "Convert a Bikram Sambat (BS/Nepali) date to Gregorian (AD/English). "
                    + "Input YYYY-MM-DD in BS, months 1 (Baisakh) to 12 (Chaitra). "
                    + "Validates the day against the real month length. Offline; supported range \(range).",
                inputSchema: dateSchema
            ) { arguments throws(ToolError) in
                try DateTools.bsToAD(arguments?["date"]?.string, dataset: dataset)
            },
            Tool(
                name: "today_bs",
                description: "Today's date in Bikram Sambat and Gregorian, in Nepal Time (UTC+05:45).",
                inputSchema: .object(["type": .string("object"), "properties": .object([:])])
            ) { _ throws(ToolError) in
                try DateTools.todayBS(dataset: dataset)
            },
        ]
    }
}
