// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import NepalKitTools
import Testing
@testable import NepalKit

/// A model that always reads the question the same way, and counts its calls.
private final class FakeRouter: AskRouter, @unchecked Sendable {
    let route: AskRoute?
    private(set) var calls = 0

    init(_ route: AskRoute?) { self.route = route }

    func route(_ question: String, festivals: [String]) async -> AskRoute? {
        calls += 1
        return route
    }
}

@MainActor
struct AskModelTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    /// Wednesday, 1 Poush 2083, mid-morning in Kathmandu.
    private func model(_ router: FakeRouter? = nil) throws -> AskModel {
        let now = try TestDates.utc(2026, 12, 16, 6, 0)
        return AskModel(router: router, timeZone: { .nepal }, now: { now })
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

    @Test func returnAsksTheModelOnlyWhenNepalKitCantRead() async throws {
        let router = FakeRouter(AskRoute(kind: .daysFromToday, days: 7))
        let ask = try model(router)
        await ask.submit("1 Magh", settings: latin)
        await ask.submit("नमस्ते साथी", settings: latin)
        #expect(router.calls == 0)
        await ask.submit("a week from now", settings: latin)
        #expect(router.calls == 1)
        #expect(ask.rows(for: "a week from now", settings: latin).first?.detail.contains("In 7 days") == true)
        #expect(!ask.failed("a week from now"))
    }

    @Test func aReadingWithNumbersTheQuestionNeverSaidIsRefused() async throws {
        let router = FakeRouter(AskRoute(kind: .date, calendar: .bikramSambat, year: 2083, month: 10, day: 1))
        let ask = try model(router)
        await ask.submit("the first of the month after next", settings: latin)
        #expect(ask.rows(for: "the first of the month after next", settings: latin).isEmpty)
        #expect(ask.failed("the first of the month after next"))
        #expect(!ask.failed("something not asked"))
    }

    @Test func aRoutesNumbersAndFestivalsAreChecked() {
        let festivals = ["Maghe Sankranti"]
        #expect(AskRoute(kind: .festival, festival: "maghe sankranti").query(question: "the winter festival", festivals: festivals)
            == .festival("Maghe Sankranti"))
        #expect(AskRoute(kind: .festival, festival: "Christmas").query(question: "x", festivals: festivals) == nil)
        #expect(AskRoute(kind: .daysFromToday, days: -14).query(question: "two weeks ago", festivals: []) == .relative(-14))
        #expect(AskRoute(kind: .daysFromToday, days: 5).query(question: "soon", festivals: []) == nil)
        #expect(AskRoute(kind: .date, month: 13, day: 1).query(question: "1", festivals: []) == nil)
        #expect(AskRoute(kind: .daysUntil, calendar: .bikramSambat, month: 10, day: 1).query(question: "until the 1st of Magh", festivals: [])
            == .daysUntil(AskDate(.bikramSambat, year: nil, month: 10, day: 1)))
        #expect(AskRoute(kind: .tithi, days: 1).query(question: "lunar day a day from now", festivals: []) == .tithi(nil, offset: 1))
        #expect(AskRoute(kind: .nextTithi, tithiDay: 15, paksha: .krishna).query(question: "new moon", festivals: [])
            == .nextTithi(day: 15, paksha: .krishna, lunarMonth: nil))
        #expect(AskRoute(kind: .nextTithi, tithiDay: 20).query(question: "x", festivals: []) == nil)
        #expect(AskRoute(kind: .upcoming).query(question: "what's on", festivals: []) == .upcoming)
        #expect(AskRoute(kind: .date).query(question: "x", festivals: []) == nil)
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
