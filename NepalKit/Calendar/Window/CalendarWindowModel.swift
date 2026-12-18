// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import os

struct CalendarChip: Hashable {
    let title: String
    let kind: ObservanceKind
    /// What it stands for, to select and show; nil for a month's first day.
    var item: CalendarItem?
}

/// The calendar window's state. It pages its own month, separately from the popover's.
@MainActor
@Observable
final class CalendarWindowModel {
    let grid: MonthGridModel
    private(set) var selected: MonthGridDay?
    /// The event or observance clicked, as Calendar selects an event.
    private(set) var selectedItem: CalendarItem?
    /// An own event that repeats, waiting for the person to confirm deleting every date.
    var eventToConfirmDeleting: PersonalEvent?
    var showsFestivals: Bool {
        didSet { store?.calendarShowsFestivals = showsFestivals }
    }
    var showsHolidays: Bool {
        didSet { store?.calendarShowsHolidays = showsHolidays }
    }
    var showsInspector = true
    var viewMode: CalendarViewMode = .month
    var showsNewEventSheet = false
    /// The person's own saved dates.
    let personalEvents: PersonalEventsModel?
    var searchText = ""
    /// The person's Apple Calendar events, when NepalKit may read them.
    let appleCalendar: AppleCalendarModel?
    /// Answers the search as a question: "next Purnima", "in 10 days".
    let ask: AskModel?
    /// Reads dates off a picture of an invitation or a patro page.
    let paper: PaperImportModel?
    private let store: SettingsStore?

    static let chipLimit = 3

    /// With a store, the Festivals and Public holidays filters are remembered.
    init(
        grid: MonthGridModel, store: SettingsStore? = nil, appleCalendar: AppleCalendarModel? = nil,
        personalEvents: PersonalEventsModel? = nil, ask: AskModel? = nil, paper: PaperImportModel? = nil
    ) {
        self.grid = grid
        self.ask = ask
        self.paper = paper
        self.store = store
        self.appleCalendar = appleCalendar
        self.personalEvents = personalEvents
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
        let days = grid.weeks.joined().compactMap { $0 }
        guard let first = days.first, let last = days.last else { return }
        appleCalendar?.load(from: first.gregorian, through: last.gregorian, timeZone: grid.timeZone)
        personalEvents?.load(from: first.bikramSambat, through: last.bikramSambat)
    }

    /// The day the day view shows: the selected one, or today.
    var shownDay: MonthGridDay? { selected ?? Self.todayCell(in: grid) }

    /// The week the week view shows: the grid's row with the shown day in it.
    var shownWeek: [MonthGridDay] {
        let rows = grid.weeks.map { $0.compactMap { $0 } }
        return rows.first { $0.contains { $0.bikramSambat == shownDay?.bikramSambat } } ?? rows.first ?? []
    }

    /// Moves the shown day by `days`, paging the month when it leaves it.
    func move(byDays days: Int) {
        guard let target = shownDay?.gregorian.advanced(byDays: days),
              let date = BikramSambatDate(target, in: grid.dataset)
        else { return }
        grid.show(MonthGridMonth(year: date.year, month: date.month))
        selected = grid.weeks.joined().compactMap { $0 }.first { $0.isInShownMonth && $0.bikramSambat == date }
    }

    /// One step back (-1) or forward (+1): a day, a week, a month or a year.
    func step(_ direction: Int) {
        switch viewMode {
        case .day: move(byDays: direction)
        case .week: move(byDays: 7 * direction)
        case .month: grid.page(by: direction)
        case .year: grid.show(MonthGridMonth(year: grid.shown.year + direction, month: grid.shown.month))
        }
    }

    func canStep(_ direction: Int) -> Bool {
        switch viewMode {
        case .day, .week:
            let days = (viewMode == .week ? 7 : 1) * direction
            return shownDay?.gregorian.advanced(byDays: days).flatMap { BikramSambatDate($0, in: grid.dataset) } != nil
        case .month: return direction < 0 ? grid.canShowPreviousMonth : grid.canShowNextMonth
        case .year: return grid.dataset.supportedRange.contains(grid.shown.year + direction)
        }
    }

    /// What the sidebar's search finds.
    /// An answer to the search as a question comes first.
    func searchResults(settings: DisplaySettings) -> [CalendarSearchResult] {
        Performance.measure("Search") { findResults(settings: settings) }
    }

    private func findResults(settings: DisplaySettings) -> [CalendarSearchResult] {
        let answers = ask?.rows(for: searchText, settings: settings) ?? []
        let found = CalendarSearch.results(
            for: searchText, today: grid.today, settings: settings, dataset: grid.dataset,
            festivals: grid.festivalCalendar, holidays: grid.holidayCalendar
        )
        return answers + found.filter { !answers.contains($0) }
    }

    /// Shows and selects `date`.
    func go(to date: BikramSambatDate) {
        grid.show(MonthGridMonth(year: date.year, month: date.month))
        selected = grid.weeks.joined().compactMap { $0 }.first { $0.isInShownMonth && $0.bikramSambat == date } ?? selected
    }

    /// A draft for the new event sheet, on the selected day.
    func newEventDraft() -> EventDraft {
        EventDraft(date: shownDay?.bikramSambat ?? grid.today ?? BikramSambatDate(year: grid.shown.year, month: grid.shown.month, day: 1))
    }

    /// Saves each event read off a picture.
    func addEvents(_ drafts: [EventDraft], settings: DisplaySettings) async {
        for draft in drafts { await addEvent(draft, settings: settings) }
    }

    /// Saves a new event, and adds its next dates to Apple Calendar when asked.
    func addEvent(_ draft: EventDraft, settings: DisplaySettings) async {
        personalEvents?.add(draft)
        guard draft.addsToAppleCalendar, let appleCalendar, let today = grid.today else { return }
        for date in draft.nextDates(from: today, in: grid.dataset) {
            guard let gregorian = GregorianDate(date, in: grid.dataset) else { continue }
            let event = CalendarEvent(title: draft.trimmedTitle, notes: date.formatted(settings), date: gregorian)
            guard await appleCalendar.add(event, announce: { _ in }) == .added else { break }
        }
    }

    /// Shows `date` in the month view, as a reminder's link asks.
    func open(_ date: BikramSambatDate) {
        viewMode = .month
        go(to: date)
    }

    /// Zooms from the year into one of its months.
    func open(_ month: MonthGridMonth) {
        grid.show(month)
        viewMode = .month
    }

    func title(settings: DisplaySettings) -> String {
        switch viewMode {
        case .day: shownDay.map { $0.bikramSambat.formatted(settings) } ?? grid.title(settings: settings)
        case .week: weekSpan(settings: settings)
        case .month: grid.title(settings: settings)
        case .year: settings.digits.format(grid.shown.year)
        }
    }

    func subtitle(settings: DisplaySettings) -> String {
        let span = { (first: GregorianDate?, last: GregorianDate?) -> String in
            guard let first, let last else { return "" }
            return "\(first.formatted(digits: settings.digits)) – \(last.formatted(digits: settings.digits))"
        }
        switch viewMode {
        case .day:
            return shownDay.map { $0.gregorian.formatted(digits: settings.digits) } ?? ""
        case .week:
            return span(shownWeek.first?.gregorian, shownWeek.last?.gregorian)
        case .month:
            return grid.gregorianSpan(settings: settings) ?? ""
        case .year:
            let first = grid.yearMonths.first?.gregorianStart
            let length = grid.dataset.monthLengths(for: grid.shown.year)?.reduce(0, +)
            return span(first, length.flatMap { first?.advanced(byDays: $0 - 1) })
        }
    }

    private func weekSpan(settings: DisplaySettings) -> String {
        guard let first = shownWeek.first?.bikramSambat, let last = shownWeek.last?.bikramSambat else { return "" }
        let short = { (date: BikramSambatDate) in date.formatted(settings, includesYear: false) }
        return "\(short(first)) – \(short(last))"
    }

    func select(_ day: MonthGridDay) {
        selected = day
        selectedItem = nil
    }

    /// Selects `item` and the day it was clicked on.
    func select(_ item: CalendarItem, on day: MonthGridDay) {
        selected = day
        selectedItem = item
    }

    /// Whether `item` is the person's own, which they may delete.
    func canDelete(_ item: CalendarItem) -> Bool {
        if case .personal = item { personalEvents != nil } else { false }
    }

    /// Delete, as Calendar does it: at once, or after asking when the event repeats.
    func deleteSelectedEvent() {
        guard case let .personal(event)? = selectedItem, personalEvents != nil else { return }
        if event.repeats == .never { delete(event) } else { eventToConfirmDeleting = event }
    }

    func delete(_ event: PersonalEvent) {
        personalEvents?.delete(event)
        if selectedItem == .personal(event) { selectedItem = nil }
        eventToConfirmDeleting = nil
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
        Performance.signposter.emitEvent("Day chips")
        let chips = observanceChips(for: day, settings: settings) + eventChips(for: day) { _ in true }
        return (Array(chips.prefix(Self.chipLimit)), max(0, chips.count - Self.chipLimit))
    }

    /// What the day and week views show above the hours: observances and all-day events.
    func allDayChips(for day: MonthGridDay, settings: DisplaySettings) -> [CalendarChip] {
        observanceChips(for: day, settings: settings) + eventChips(for: day, where: \.isAllDay)
    }

    private func eventChips(for day: MonthGridDay, where include: (AppleCalendarEvent) -> Bool) -> [CalendarChip] {
        (appleCalendar?.events(on: day.gregorian) ?? []).filter(include).map {
            CalendarChip(title: $0.title, kind: .appleCalendar($0.color), item: .apple($0))
        }
    }

    private func observanceChips(for day: MonthGridDay, settings: DisplaySettings) -> [CalendarChip] {
        var chips: [CalendarChip] = []
        if day.bikramSambat.day == 1 {
            let month = BikramSambatDate.monthName(day.bikramSambat.month, style: settings.monthNames)
            chips.append(CalendarChip(title: Strings.monthBegins(month), kind: .monthStart))
        }
        if showsFestivals {
            chips += day.festivals.map { CalendarChip(title: $0.name(style: settings.monthNames), kind: .festival, item: .festival($0)) }
        }
        if showsHolidays, day.isNationwideHoliday {
            chips.append(CalendarChip(
                title: Strings.publicHoliday(.nationwide, monthNames: settings.monthNames), kind: .publicHoliday, item: .publicHoliday
            ))
        }
        chips += (personalEvents?.events(on: day.bikramSambat) ?? []).map {
            CalendarChip(title: $0.title, kind: .personalEvent, item: .personal($0))
        }
        return chips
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
