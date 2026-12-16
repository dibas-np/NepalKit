// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

struct TodayObservances {
    let festivals: [Festival]
    let isPublicHoliday: Bool
    let saysPublicHoliday: Bool

    init(_ day: BikramSambatDate, festivals: FestivalCalendar, holidays: PublicHolidayCalendar) {
        self.festivals = holidays.observances(on: day, festivals: festivals)
        self.isPublicHoliday = holidays.isNationwideHoliday(day)
        let namedOnlyByGazette = festivals.festivals(on: day).isEmpty && !self.festivals.isEmpty
        self.saysPublicHoliday = isPublicHoliday && !namedOnlyByGazette
    }

    func line(monthNames: MonthNameStyle) -> String? {
        guard !festivals.isEmpty || isPublicHoliday else { return nil }
        return Strings.todayFestivalLine(
            festivals.map { $0.name(style: monthNames) }, isPublicHoliday: saysPublicHoliday, monthNames: monthNames
        )
    }
}
