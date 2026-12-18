// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// A personal event being written in the new event sheet.
struct EventDraft: Equatable {
    var title = ""
    var date: BikramSambatDate {
        didSet { matchTithiToDate() }
    }
    var repeats: EventRepeat = .never
    /// The lunar month and tithi a moon-following event keeps; they start as the date's own.
    var lunarMonth = 1
    var paksha: Paksha = .shukla
    var tithiDay = 1
    var alert: EventAlert = .dayBefore
    var addsToAppleCalendar = false
    var showsOnWatch = true

    static let previewCount = 3

    init(date: BikramSambatDate, title: String = "", repeats: EventRepeat = .never) {
        self.date = date
        self.title = title
        self.repeats = repeats
        matchTithiToDate()
    }

    var lunarDay: LunarDay? {
        Tithi(paksha: paksha, day: tithiDay).flatMap { LunarDay(month: lunarMonth, tithi: $0) }
    }

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    func isValid(in dataset: CalendarDataset = AppData.dataset) -> Bool {
        !trimmedTitle.isEmpty && GregorianDate(date, in: dataset) != nil
    }

    /// The next dates from `from`, for the sheet to show before saving.
    func nextDates(from: BikramSambatDate, in dataset: CalendarDataset = AppData.dataset) -> [BikramSambatDate] {
        repeats.dates(startingOn: date, lunarDay: repeats.followsTheMoon ? lunarDay : nil, from: from,
                      count: Self.previewCount, in: dataset)
    }

    func makeEvent() -> PersonalEvent {
        PersonalEvent(
            title: trimmedTitle, date: date, repeats: repeats, lunarDay: repeats.followsTheMoon ? lunarDay : nil,
            alertDaysBefore: alert.daysBefore, showsOnWatch: showsOnWatch, showsInAppleCalendar: addsToAppleCalendar
        )
    }

    private mutating func matchTithiToDate() {
        guard let day = LunarDay(date, in: AppData.dataset) else { return }
        lunarMonth = day.month
        paksha = day.tithi.paksha
        tithiDay = day.tithi.day
    }
}
