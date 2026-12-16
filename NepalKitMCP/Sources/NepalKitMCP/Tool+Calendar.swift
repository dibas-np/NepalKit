// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools

extension Tool {
    /// Date arithmetic, festivals and tithis, from NepalKitTools. Calendar facts
    /// only: nothing personal leaves the Mac through this server.
    static func calendarTools(dataset: CalendarDataset, now: @escaping @Sendable () -> Date) -> [Tool] {
        let tools = { @Sendable () throws(ToolFailure) -> CalendarTools in
            guard let today = GregorianDate.today(now: now(), timeZone: .nepal) else { throw ToolFailure("Today is outside the calendar.") }
            return CalendarTools(today: today, dataset: dataset)
        }
        return dateTools(tools) + festivalTools(tools) + tithiTools(tools)
    }

    private typealias CalendarSource = @Sendable () throws(ToolFailure) -> CalendarTools

    private static let calendarProperty = JSONValue.object([
        "type": .string("string"), "enum": .array([.string("bs"), .string("ad")]),
        "description": .string("The calendar the dates are in: bs (Bikram Sambat) or ad (Gregorian). Default bs."),
    ])

    private static func text(_ description: String) -> JSONValue {
        .object(["type": .string("string"), "description": .string(description)])
    }

    private static func integer(_ description: String) -> JSONValue {
        .object(["type": .string("integer"), "description": .string(description)])
    }

    private static func schema(_ properties: [String: JSONValue], required: [String]) -> JSONValue {
        .object(["type": .string("object"), "properties": .object(properties), "required": .array(required.map(JSONValue.string))])
    }

    private static func dateTools(_ tools: @escaping CalendarSource) -> [Tool] {
        [
            Tool(
                name: "days_between",
                description: "Days from one date to another (negative if the second is earlier), in BS or AD.",
                inputSchema: schema(["from": text("Start date, YYYY-MM-DD"), "to": text("End date, YYYY-MM-DD"), "calendar": calendarProperty],
                                    required: ["from", "to"])
            ) { arguments throws(ToolError) in
                let kind = try calendarKind(arguments)
                let days = try run { () throws(ToolFailure) in
                    try tools().days(from: dayInput(arguments?["from"]?.string, kind), to: dayInput(arguments?["to"]?.string, kind))
                }
                return ["days": days]
            },
            Tool(
                name: "add_days",
                description: "The date a number of days after (or before, if negative) a BS or AD date, in both calendars.",
                inputSchema: schema(["date": text("Date, YYYY-MM-DD"), "days": integer("Days to add; negative to go back"), "calendar": calendarProperty],
                                    required: ["date", "days"])
            ) { arguments throws(ToolError) in
                let kind = try calendarKind(arguments)
                guard let days = arguments?["days"]?.int else { throw ToolError(message: "Missing 'days', a whole number.") }
                return try run { () throws(ToolFailure) in try tools().adding(days, to: dayInput(arguments?["date"]?.string, kind)) }
            },
        ]
    }

    private static func festivalTools(_ tools: @escaping CalendarSource) -> [Tool] {
        [
            Tool(
                name: "festival_date",
                description: "When a Nepali festival or public holiday next falls, by English or Nepali name, in both calendars. "
                    + "Festival data covers \(describeYears(FestivalCalendar.panchanga.years)).",
                inputSchema: schema(["name": text("Festival name, e.g. Maghe Sankranti or माघे सङ्क्रान्ति")], required: ["name"])
            ) { arguments throws(ToolError) in
                try run { () throws(ToolFailure) in try tools().festival(named: arguments?["name"]?.string ?? "") }
            },
            Tool(
                name: "upcoming_festivals",
                description: "The next days with a festival or public holiday in Nepal, from today.",
                inputSchema: schema(["count": integer("How many days, 1 to 30. Default 5.")], required: [])
            ) { arguments throws(ToolError) in
                try run { () throws(ToolFailure) in try tools().upcoming(arguments?["count"]?.int ?? 5) }
            },
        ]
    }

    private static func tithiTools(_ tools: @escaping CalendarSource) -> [Tool] {
        [
            Tool(
                name: "tithi",
                description: "The tithi, lunar month and nakshatra of a date at Kathmandu sunrise, computed from the Sun and Moon. "
                    + "Can differ by a day from a printed Panchanga near sunrise.",
                inputSchema: schema(["date": text("Date, YYYY-MM-DD"), "calendar": calendarProperty], required: ["date"])
            ) { arguments throws(ToolError) in
                let kind = try calendarKind(arguments)
                return try run { () throws(ToolFailure) in try tools().tithi(on: dayInput(arguments?["date"]?.string, kind)) }
            },
            Tool(
                name: "next_tithi",
                description: "The next dates a tithi falls on: every lunar month, or once a year in a given lunar month "
                    + "(for a tithi birthday or shraddha).",
                inputSchema: schema([
                    "paksha": .object(["type": .string("string"), "enum": .array([.string("shukla"), .string("krishna")])]),
                    "day": integer("Day of the paksha, 1 to 15 (15 is Purnima or Aunsi)"),
                    "lunar_month": integer("Optional lunar month, 1 (Baisakh) to 12 (Chaitra), for a yearly date"),
                    "count": integer("How many dates, 1 to 12. Default 3."),
                ], required: ["paksha", "day"])
            ) { arguments throws(ToolError) in
                guard let paksha = arguments?["paksha"]?.string.flatMap(Paksha.init(rawValue:)),
                      let tithi = arguments?["day"]?.int.flatMap({ Tithi(paksha: paksha, day: $0) })
                else { throw ToolError(message: "Pass 'paksha' (shukla or krishna) and 'day' (1 to 15).") }
                return try run { () throws(ToolFailure) in
                    try tools().nextDates(of: tithi, lunarMonth: arguments?["lunar_month"]?.int, count: arguments?["count"]?.int ?? 3)
                }
            },
        ]
    }

    private static func calendarKind(_ arguments: JSONValue?) throws(ToolError) -> CalendarKind {
        switch arguments?["calendar"]?.string?.lowercased() {
        case nil, "bs": .bikramSambat
        case "ad": .gregorian
        case let other?: throw ToolError(message: "Unknown calendar '\(other)'. Use bs or ad.")
        }
    }

    private static func dayInput(_ raw: String?, _ kind: CalendarKind) throws(ToolFailure) -> DayInput {
        do {
            let date = try DateArgument(raw)
            return DayInput(kind, year: date.year, month: date.month, day: date.day)
        } catch {
            throw ToolFailure(error.message)
        }
    }

    /// Runs a calendar tool, turning its failure into the server's error.
    private static func run<T>(_ body: () throws(ToolFailure) -> T) throws(ToolError) -> T {
        do {
            return try body()
        } catch {
            throw ToolError(message: error.message)
        }
    }
}
