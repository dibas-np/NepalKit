// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreGraphics
import Foundation
import NepalKitCore
import NepalKitTools
import Observation

/// A date found on paper, to add as an event once the person confirms it.
struct PaperCandidate: Identifiable, Equatable {
    let id = UUID()
    var title: String
    let date: BikramSambatDate
    /// The line it was read from.
    var line = ""
    var isIncluded = true
}

/// Paper to calendar: reads an invitation or a patro page, finds its dates
/// with NepalKit's own parser, and adds the ones the person keeps.
@MainActor
@Observable
final class PaperImportModel {
    var candidates: [PaperCandidate] = []
    var addsToAppleCalendar = false
    private(set) var isReading = false
    /// The read in progress has taken longer than `slowAfter`.
    private(set) var isSlow = false
    /// The last picture had no date NepalKit could read.
    private(set) var foundNothing = false
    var isShowing = false

    @ObservationIgnored private let reader: any PaperReader
    @ObservationIgnored private let timeZone: () -> TimeZone
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let slowAfter: Duration
    @ObservationIgnored private var isPrepared = false

    init(
        reader: any PaperReader, timeZone: @escaping () -> TimeZone, now: @escaping () -> Date = { .now },
        slowAfter: Duration = .seconds(3)
    ) {
        self.reader = reader
        self.timeZone = timeZone
        self.now = now
        self.slowAfter = slowAfter
    }

    /// Readies the reader once, when the first picture is dragged over the window.
    func prepare() async {
        guard !isPrepared else { return }
        isPrepared = true
        await reader.prepare()
    }

    /// Reads `picture` and shows what it found.
    func read(_ picture: PaperPicture?) async {
        isShowing = true
        isReading = true
        let slow = Task { [slowAfter] in
            try? await Task.sleep(for: slowAfter)
            if !Task.isCancelled { isSlow = true }
        }
        defer {
            slow.cancel()
            isReading = false
            isSlow = false
        }
        var lines: [String] = []
        if let image = picture?.image { lines = (try? await reader.lines(in: image)) ?? [] }
        candidates = Self.candidates(in: lines, tools: tools())
        foundNothing = candidates.isEmpty
    }

    static func candidates(in lines: [String], tools: CalendarTools?) -> [PaperCandidate] {
        guard let tools else { return [] }
        return PaperDates.find(in: lines).compactMap { paper in
            guard let day = try? tools.day(tools.resolve(paper.date)) else { return nil }
            let date = BikramSambatDate(year: day.bikramSambat.year, month: day.bikramSambat.month, day: day.bikramSambat.day)
            return PaperCandidate(title: paper.title, date: date, line: paper.line)
        }
    }

    /// The drafts for the dates the person kept.
    func chosenDrafts() -> [EventDraft] {
        candidates.filter(\.isIncluded).map { candidate in
            var draft = EventDraft(date: candidate.date, title: candidate.title)
            draft.addsToAppleCalendar = addsToAppleCalendar
            return draft
        }
    }

    func dismiss() {
        isShowing = false
        candidates = []
        foundNothing = false
    }

    private func tools() -> CalendarTools? {
        GregorianDate.today(now: now(), timeZone: timeZone()).map { CalendarTools(today: $0, dataset: AppData.dataset) }
    }
}
