// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import NepalKitTools
import Observation

/// Answers typed questions: NepalKit's own parser first, as the person types;
/// on Return, Apple's on-device model for an English question it couldn't
/// read. The model only reads the question; NepalKit works out every date.
@MainActor
@Observable
final class AskModel {
    private(set) var isRouting = false
    private var submitted: (question: String, rows: [CalendarSearchResult])?

    @ObservationIgnored private let router: (any AskRouter)?
    @ObservationIgnored private let timeZone: () -> TimeZone
    @ObservationIgnored private let now: () -> Date

    init(router: (any AskRouter)? = nil, timeZone: @escaping () -> TimeZone, now: @escaping () -> Date = { .now }) {
        self.router = router
        self.timeZone = timeZone
        self.now = now
    }

    /// The answer to `question` so far: NepalKit's own, or the model's after Return.
    func rows(for question: String, settings: DisplaySettings) -> [CalendarSearchResult] {
        let own = ownRows(for: question, settings: settings)
        guard own.isEmpty, let submitted, submitted.question == question else { return own }
        return submitted.rows
    }

    /// Whether `question` was submitted and nothing could answer it.
    func failed(_ question: String) -> Bool {
        !isRouting && submitted?.question == question && submitted?.rows.isEmpty == true
    }

    /// On Return: asks the model when NepalKit's own reading found nothing.
    func submit(_ question: String, settings: DisplaySettings) async {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, ownRows(for: question, settings: settings).isEmpty else { return }
        var rows: [CalendarSearchResult] = []
        if let router, let tools = tools(), !trimmed.contains(where: Self.isDevanagari) {
            isRouting = true
            let festivals = tools.festivalNames()
            let route = await router.route(trimmed, festivals: festivals)
            if let query = route?.query(question: trimmed, festivals: festivals), let answer = try? tools.answer(query) {
                rows = AskAnswerRows.rows(answer, settings: settings)
            }
            isRouting = false
        }
        submitted = (question, rows)
    }

    /// Puts an answer on the pasteboard as one line.
    func copy(_ row: CalendarSearchResult, to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        pasteboard.setString("\(row.title) · \(row.detail)", forType: .string)
    }

    private func ownRows(for question: String, settings: DisplaySettings) -> [CalendarSearchResult] {
        guard let query = AskParser.parse(question), let tools = tools(), let answer = try? tools.answer(query) else { return [] }
        return AskAnswerRows.rows(answer, settings: settings)
    }

    private func tools() -> CalendarTools? {
        GregorianDate.today(now: now(), timeZone: timeZone()).map { CalendarTools(today: $0, dataset: AppData.dataset) }
    }

    /// The on-device model reads English only.
    private static func isDevanagari(_ character: Character) -> Bool {
        character.unicodeScalars.contains { (0x0900 ... 0x097F).contains($0.value) }
    }
}
