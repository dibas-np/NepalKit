// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Observation

/// The festivals window: upcoming festivals and holidays, filtered and
/// searched, and the ones the person follows.
@MainActor
@Observable
final class FestivalsModel {
    var filter: FestivalFilter = .all
    var searchText = ""
    var selectionID: FestivalItem.ID?
    private(set) var followed: Set<String>
    private(set) var today: BikramSambatDate?

    private let dataset: CalendarDataset
    private let festivals: FestivalCalendar
    private let holidays: PublicHolidayCalendar
    private let store: SettingsStore?
    private let timeZone: TimeZone

    init(
        dataset: CalendarDataset = AppData.dataset, festivals: FestivalCalendar = .panchanga,
        holidays: PublicHolidayCalendar = .gazette, now: Date = .now, timeZone: TimeZone = .nepal, store: SettingsStore? = nil
    ) {
        self.dataset = dataset
        self.festivals = festivals
        self.holidays = holidays
        self.store = store
        self.timeZone = timeZone
        followed = store?.followedFestivals ?? []
        today = BikramSambatDate.today(now: now, timeZone: timeZone, in: dataset)
        selectionID = upcoming.first?.id
    }

    /// Takes the followed festivals saved elsewhere, such as by another Mac.
    func reload() {
        if let saved = store?.followedFestivals, saved != followed { followed = saved }
    }

    func refreshToday(now: Date) {
        today = BikramSambatDate.today(now: now, timeZone: timeZone, in: dataset)
    }

    /// Every festival and holiday from today to the end of the data, in order.
    var upcoming: [FestivalItem] {
        let days = Set(festivals.allEntries.map(\.day)).union(holidays.allEntries.map(\.day))
        return days.filter { day in today.map { day >= $0 } ?? true }.sorted().flatMap { day -> [FestivalItem] in
            guard let gregorian = GregorianDate(day, in: dataset) else { return [] }
            let isHoliday = holidays.isNationwideHoliday(day)
            return holidays.observances(on: day, festivals: festivals).map {
                FestivalItem(date: day, gregorian: gregorian, festival: $0, isPublicHoliday: isHoliday)
            }
        }
    }

    /// The list after the filter and the search.
    var shown: [FestivalItem] {
        upcoming.filter { item in
            switch filter {
            case .all: true
            case .holidays: item.isPublicHoliday
            case .following: followed.contains(item.followKey)
            }
        }
        .filter { item in
            searchText.isEmpty || item.festival.english.localizedStandardContains(searchText)
                || item.festival.nepali.localizedStandardContains(searchText)
        }
    }

    var selected: FestivalItem? {
        upcoming.first { $0.id == selectionID }
    }

    func daysUntil(_ item: FestivalItem) -> Int? {
        guard let today, let from = GregorianDate(today, in: dataset) else { return nil }
        return from.days(until: item.gregorian)
    }

    func isFollowed(_ item: FestivalItem) -> Bool {
        followed.contains(item.followKey)
    }

    /// Follows the festival with this English name; false when none is ahead.
    @discardableResult
    func follow(named english: String) -> Bool {
        guard let item = upcoming.first(where: { $0.followKey == english }) else { return false }
        setFollowed(true, item)
        return true
    }

    func setFollowed(_ follows: Bool, _ item: FestivalItem) {
        if follows {
            followed.insert(item.followKey)
        } else {
            followed.remove(item.followKey)
        }
        store?.followedFestivals = followed
    }
}
