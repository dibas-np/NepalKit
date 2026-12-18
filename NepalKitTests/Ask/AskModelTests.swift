// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import NepalKitTools
import Testing
@testable import NepalKit

@MainActor
struct AskModelTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    /// Wednesday, 1 Poush 2083, mid-morning in Kathmandu.
    private func model() throws -> AskModel {
        let now = try TestDates.utc(2026, 12, 16, 6, 0)
        return AskModel(timeZone: { .nepal }, now: { now })
    }

    @Test func ownAnswersComeAsTheQuestionIsTyped() throws {
        let ask = try model()
        let magh = ask.rows(for: "1 Magh", settings: latin)
        #expect(magh.map(\.title) == ["Friday, 1 Magh 2083"] || magh.first?.title.contains("1 Magh 2083") == true)
        #expect(magh.first?.detail.contains("15 January 2027") == true && magh.first?.detail.contains("In 30 days") == true)
        #expect(ask.rows(for: "days until 1 Magh", settings: latin).first?.title == "30 days")
        #expect(ask.rows(for: "next purnima", settings: latin).first?.title == "Purnima")
        #expect(ask.rows(for: "माघ शुक्ल पञ्चमी", settings: latin).first?.title == "Magh Shukla Panchami")
        #expect(ask.rows(for: "tomorrow", settings: latin).first?.detail.contains("Tomorrow") == true)
        #expect(ask.rows(for: "आजको तिथि", settings: DisplaySettings(digits: .devanagari, monthNames: .nepali)).count == 1)
        #expect(ask.rows(for: "upcoming festivals", settings: latin).count == 5)
        #expect(ask.rows(for: "nonsense words", settings: latin).isEmpty)
    }

    @Test func aFestivalThatHasPassedSaysWhenItWas() throws {
        let ask = try model()
        // This year's Dashain has passed, and the festival data ends with 2083.
        #expect(ask.rows(for: "दशैं कहिले", settings: latin).isEmpty)
        #expect(ask.note(for: "दशैं कहिले", settings: latin) == """
            Dashain holiday has passed for this year; the last day was 6 Kartik 2083. \
            NepalKit's festival dates run through 2083 BS, so the next isn't known yet.
            """)
        let nepali = DisplaySettings(digits: .devanagari, monthNames: .nepali)
        #expect(ask.note(for: "when is dashain", settings: nepali)?.hasPrefix("दशैं बिदा has passed") == true)
        #expect(ask.note(for: "festival of lights", settings: latin)?.hasPrefix("Laxmi Puja") == true)
        #expect(ask.note(for: "when is Maghe Sankranti", settings: latin) == nil)
        #expect(ask.note(for: "nonsense words", settings: latin) == nil)
    }

    @Test func returnSaysSoWhenNothingAnswers() throws {
        let ask = try model()
        #expect(!ask.failed("nonsense words", settings: latin))
        ask.submit("nonsense words")
        #expect(ask.failed("nonsense words", settings: latin))
        #expect(!ask.failed("nonsense word", settings: latin))
        ask.submit("1 Magh")
        #expect(!ask.failed("1 Magh", settings: latin))
        ask.submit("   ")
        #expect(!ask.failed("   ", settings: latin))
        // Another name for a festival still ahead.
        #expect(ask.rows(for: "festival of colours", settings: latin).first?.detail.contains("Holi") == true)
    }

    @Test func anAnswerCopiesAsOneLine() throws {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("AskModelTests-\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        try model().copy(CalendarSearchResult(title: "Purnima", detail: "3 January 2027", date: BikramSambatDate(year: 2083, month: 9, day: 19)),
                         to: pasteboard)
        #expect(pasteboard.string(forType: .string) == "Purnima · 3 January 2027")
    }

    @Test func wordingCountsDaysInTheChosenDigits() {
        #expect(Strings.askWhen(0, digits: .latin) == Strings.todayLabel)
        #expect(Strings.askWhen(-1, digits: .latin) == Strings.yesterdayLabel)
        #expect(Strings.askWhen(-3, digits: .latin) == "3 days ago")
        #expect(Strings.askWhen(12, digits: .devanagari) == "In १२ days")
        #expect(Strings.askDayCount(1, digits: .devanagari) == "१ day")
        #expect(Strings.askDayCount(-2, digits: .latin) == "2 days ago")
    }
}
