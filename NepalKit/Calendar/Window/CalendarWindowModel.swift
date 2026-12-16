// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

struct CalendarChip: Hashable {
    let title: String
    let kind: ObservanceKind
}

/// The calendar window's state. It pages its own month, separately from the popover's.
@MainActor
@Observable
final class CalendarWindowModel {
    let grid: MonthGridModel
    private(set) var selected: MonthGridDay?
    var showsFestivals: Bool {
        didSet { store?.calendarShowsFestivals = showsFestivals }
    }
    var showsHolidays: Bool {
        didSet { store?.calendarShowsHolidays = showsHolidays }
    }
    var showsInspector = true
    /// The person's Apple Calendar events, when NepalKit may read them.
    let appleCalendar: AppleCalendarModel?
    private let store: SettingsStore?

    static let chipLimit = 3

    /// With a store, the Festivals and Public holidays filters are remembered.
    init(grid: MonthGridModel, store: SettingsStore? = nil, appleCalendar: AppleCalendarModel? = nil) {
        self.grid = grid
        self.store = store
        self.appleCalendar = appleCalendar
        showsFestivals = store?.calendarShowsFestivals ?? true
        showsHolidays = store?.calendarShowsHolidays ?? true
        selected = Self.todayCell(in: grid)
    }

    var shownDays: [MonthGridDay] {
        grid.weeks.joined().compactMap { $0 }.filter(\.isInShownMonth)
    }

    var festivalCount: Int { shownDays.reduce(0) { $0 + $1.festivals.count } }

    var holidayCount: Int { shownDays.filter(\.isNationwideHoliday).count }

    /// Reads the Apple Calendar events for every day the grid shows.
    func loadEvents() {
        let days = grid.weeks.joined().compactMap { $0 }.map(\.gregorian)
        guard let first = days.min(), let last = days.max() else { return }
        appleCalendar?.load(from: first, through: last, timeZone: grid.timeZone)
    }

    func select(_ day: MonthGridDay) {
        selected = day
    }

    func showToday(now: Date) {
        grid.showToday(now: now)
        selected = Self.todayCell(in: grid)
    }

    func isSelected(_ day: MonthGridDay) -> Bool {
        selected?.bikramSambat == day.bikramSambat
    }

    /// Whether the day's number takes the holiday colour.
    func marksAsHoliday(_ day: MonthGridDay) -> Bool {
        day.isWeeklyHoliday || (showsHolidays && day.isNationwideHoliday)
    }

    /// The chips a cell shows, at most `chipLimit`, and how many more there are.
    func chips(for day: MonthGridDay, settings: DisplaySettings) -> (shown: [CalendarChip], more: Int) {
        var chips: [CalendarChip] = []
        if day.bikramSambat.day == 1 {
            let month = BikramSambatDate.monthName(day.bikramSambat.month, style: settings.monthNames)
            chips.append(CalendarChip(title: Strings.monthBegins(month), kind: .monthStart))
        }
        if showsFestivals {
            chips += day.festivals.map { CalendarChip(title: $0.name(style: settings.monthNames), kind: .festival) }
        }
        if showsHolidays, day.isNationwideHoliday {
            chips.append(CalendarChip(title: Strings.publicHoliday(.nationwide, monthNames: settings.monthNames), kind: .publicHoliday))
        }
        chips += (appleCalendar?.events(on: day.gregorian) ?? []).map { CalendarChip(title: $0.title, kind: .appleCalendar($0.color)) }
        return (Array(chips.prefix(Self.chipLimit)), max(0, chips.count - Self.chipLimit))
    }

    /// The Gregorian day under a cell's number, with its month where one starts.
    func gregorianLabel(for day: MonthGridDay, settings: DisplaySettings) -> String {
        let number = settings.digits.format(day.gregorian.day)
        guard day.gregorian.day == 1 || day.bikramSambat.day == 1 else { return number }
        return "\(GregorianDate.monthName(day.gregorian.month).prefix(3)) \(number)"
    }

    /// Today's date in Nepal Time, and its weekday, Gregorian date and time.
    static func todayInNepal(now: Date, settings: DisplaySettings, dataset: CalendarDataset = AppData.dataset)
        -> (date: String, detail: String)? {
        guard let today = BikramSambatDate.today(now: now, timeZone: .nepal, in: dataset),
              let gregorian = GregorianDate.today(now: now, timeZone: .nepal)
        else { return nil }
        let time = settings.digits.formatTime(now, in: .nepal, twentyFourHour: true, showsSeconds: false)
        let weekday = gregorian.weekday.flatMap { BikramSambatDate.weekdayName($0, style: settings.monthNames) }
        let parts = [weekday, gregorian.formatted(digits: settings.digits), "\(time) \(Strings.nepalTimeLabel)"]
        return (today.formatted(settings), parts.compactMap { $0 }.joined(separator: " \(Strings.weekdaySeparator) "))
    }

    /// Moves today forward at midnight or on a late first open. A selection
    /// that was on today follows it, into the next month if that month was showing.
    func refreshToday(now: Date) {
        let followsToday = selected?.isToday ?? true
        let wasShowingToday = grid.isShowingTodayMonth
        grid.refreshToday(now: now)
        guard followsToday else { return }
        if wasShowingToday, !grid.isShowingTodayMonth { grid.showToday(now: now) }
        selected = Self.todayCell(in: grid) ?? selected
    }

    private static func todayCell(in grid: MonthGridModel) -> MonthGridDay? {
        grid.weeks.joined().compactMap { $0 }.first(where: \.isToday)
    }
}
