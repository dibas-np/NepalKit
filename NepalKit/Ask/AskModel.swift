// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import NepalKitTools
import Observation

@MainActor
@Observable
final class AskModel {
    private var submitted: String?

    @ObservationIgnored private let timeZone: () -> TimeZone
    @ObservationIgnored private let now: () -> Date

    init(timeZone: @escaping () -> TimeZone, now: @escaping () -> Date = { .now }) {
        self.timeZone = timeZone
        self.now = now
    }

    func rows(for question: String, settings: DisplaySettings) -> [CalendarSearchResult] {
        guard let query = AskParser.parse(question), let tools = tools(), let answer = try? tools.answer(query) else { return [] }
        return AskAnswerRows.rows(answer, settings: settings)
    }

    func note(for question: String, settings: DisplaySettings) -> String? {
        guard case let .festival(name)? = AskParser.parse(question), let tools = tools(),
              (try? tools.festival(named: name)) == nil, let last = tools.lastFestival(named: name),
              let through = tools.festivals.years.max()
        else { return nil }
        let day = last.day.bikramSambat, date = BikramSambatDate(year: day.year, month: day.month, day: day.day)
        let festival = settings.monthNames == .nepali ? last.observance.nepali : last.observance.english
        return Strings.askFestivalPassed(festival, on: date.formatted(settings), through: settings.digits.format(through))
    }

    func submit(_ question: String) {
        submitted = question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : question
    }

    func failed(_ question: String, settings: DisplaySettings) -> Bool {
        submitted == question && rows(for: question, settings: settings).isEmpty
    }

    func copy(_ row: CalendarSearchResult, to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        pasteboard.setString("\(row.title) · \(row.detail)", forType: .string)
    }

    private func tools() -> CalendarTools? {
        GregorianDate.today(now: now(), timeZone: timeZone()).map { CalendarTools(today: $0, dataset: AppData.dataset) }
    }
}
