// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore
@testable import NepalKit

@MainActor
struct CalendarEventTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let nepali = DisplaySettings(digits: .devanagari, monthNames: .nepali)

    @Test func aFestivalDayIsTitledByItsFestivals() throws {
        let model = try MonthGridModel.kartik2083()
        let event = model.calendarEvent(for: try model.shownDay(4), settings: latin)
        #expect(event.title.contains("Vijaya Dashami"))
        #expect(event.date == GregorianDate(year: 2026, month: 10, day: 21))
        #expect(event.notes.hasPrefix("4 Kartik 2083 · 21 October 2026"))
        #expect(event.notes.contains("Public holiday"))
    }

    @Test func aPlainDayIsTitledByItsBikramSambatDate() throws {
        let model = try MonthGridModel.kartik2083()
        let event = model.calendarEvent(for: try model.shownDay(9), settings: latin)
        #expect(event.title == "9 Kartik 2083")
        #expect(!event.notes.contains("\n"))
    }

    @Test func theEventFollowsTheMonthNameSetting() throws {
        let model = try MonthGridModel.kartik2083()
        let event = model.calendarEvent(for: try model.shownDay(9), settings: nepali)
        #expect(event.title == "९ कात्तिक २०८३")
    }
}
