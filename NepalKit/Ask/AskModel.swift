// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import NepalKitTools
import Observation

/// Answers typed questions about dates, tithis and festivals as the person
/// types, with NepalKit's own parser and data. No model: Apple's on-device
/// model, tried as a fallback, named the wrong festival more often than not.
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

    /// NepalKit's answer to `question`, as rows; empty when it can't read it.
    func rows(for question: String, settings: DisplaySettings) -> [CalendarSearchResult] {
        guard let query = AskParser.parse(question), let tools = tools(), let answer = try? tools.answer(query) else { return [] }
        return AskAnswerRows.rows(answer, settings: settings)
    }

    /// Why nothing answers `question`, when NepalKit knows: a festival whose
    /// date this year has passed, with no later one in its data.
    func note(for question: String, settings: DisplaySettings) -> String? {
        guard case let .festival(name)? = AskParser.parse(question), let tools = tools(),
              (try? tools.festival(named: name)) == nil, let last = tools.lastFestival(named: name),
              let through = tools.festivals.years.max()
        else { return nil }
        let day = last.day.bikramSambat, date = BikramSambatDate(year: day.year, month: day.month, day: day.day)
        let festival = settings.monthNames == .nepali ? last.observance.nepali : last.observance.english
        return Strings.askFestivalPassed(festival, on: date.formatted(settings), through: settings.digits.format(through))
    }

    /// On Return: from now on, say so if nothing answers the question.
    func submit(_ question: String) {
        submitted = question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : question
    }

    /// Whether Return was pressed on `question` and nothing answers it.
    func failed(_ question: String, settings: DisplaySettings) -> Bool {
        submitted == question && rows(for: question, settings: settings).isEmpty
    }

    /// Puts an answer on the pasteboard as one line.
    func copy(_ row: CalendarSearchResult, to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        pasteboard.setString("\(row.title) · \(row.detail)", forType: .string)
    }

    private func tools() -> CalendarTools? {
        GregorianDate.today(now: now(), timeZone: timeZone()).map { CalendarTools(today: $0, dataset: AppData.dataset) }
    }
}
