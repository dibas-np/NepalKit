// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import os

struct CalendarChip: Hashable {
    let title: String
    let kind: ObservanceKind
    var item: CalendarItem?
}

@MainActor
@Observable
final class CalendarWindowModel {
    let grid: MonthGridModel
    private(set) var selected: MonthGridDay?
    private(set) var selectedItem: CalendarItem?
    private var detailedItem: DetailedItem?
    private(set) var itemToOpen: CalendarItem?
    var itemToConfirmDeleting: CalendarItem?
    var itemToEdit: CalendarItem?
    var changeFailed = false
    var showsFestivals: Bool {
        didSet { store?.calendarShowsFestivals = showsFestivals }
    }
    var showsHolidays: Bool {
        didSet { store?.calendarShowsHolidays = showsHolidays }
    }
    var showsInspector = true
    var viewMode: CalendarViewMode = .month
    var showsNewEventSheet = false
    var startedEvent: EventDraft?
    let personalEvents: PersonalEventsModel?
    var searchText = ""
    let appleCalendar: AppleCalendarModel?
    let ask: AskModel?
    let paper: PaperImportModel?
    private let store: SettingsStore?

    private struct DetailedItem: Equatable {
        let item: CalendarItem
        let day: BikramSambatDate
    }

    static let chipLimit = 3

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

    func loadEvents() {
        let days = grid.weeks.joined().compactMap { $0 }
        guard let first = days.first, let last = days.last else { return }
        appleCalendar?.load(from: first.gregorian, through: last.gregorian, timeZone: grid.timeZone)
        personalEvents?.load(from: first.bikramSambat, through: last.bikramSambat, in: grid.timeZone)
    }

    var shownDay: MonthGridDay? { selected ?? Self.todayCell(in: grid) }

    var shownWeek: [MonthGridDay] {
        let rows = grid.weeks.map { $0.compactMap { $0 } }
        return rows.first { $0.contains { $0.bikramSambat == shownDay?.bikramSambat } } ?? rows.first ?? []
    }

    func move(byDays days: Int) {
        guard let target = shownDay?.gregorian.advanced(byDays: days),
              let date = BikramSambatDate(target, in: grid.dataset)
        else { return }
        selectedItem = nil
        grid.show(MonthGridMonth(year: date.year, month: date.month))
        selected = grid.weeks.joined().compactMap { $0 }.first { $0.isInShownMonth && $0.bikramSambat == date }
    }

    func step(_ direction: Int) {
        hideDetails()
        switch viewMode {
        case .day: move(byDays: direction)
        case .week: move(byDays: 7 * direction)
        case .month: show(direction < 0 ? grid.shown.previous : grid.shown.next)
        case .year: show(MonthGridMonth(year: grid.shown.year + direction, month: grid.shown.month))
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

    func go(to date: BikramSambatDate) {
        hideDetails()
        selectedItem = nil
        grid.show(MonthGridMonth(year: date.year, month: date.month))
        selected = grid.weeks.joined().compactMap { $0 }.first { $0.isInShownMonth && $0.bikramSambat == date } ?? selected
    }

    func newEventDraft() -> EventDraft {
        if let startedEvent { return startedEvent }
        let day = shownDay?.bikramSambat ?? grid.today ?? BikramSambatDate(year: grid.shown.year, month: grid.shown.month, day: 1)
        var draft = EventDraft(date: day)
        draft.timeZone = grid.timeZone
        return draft
    }

    func addEvents(_ drafts: [EventDraft], settings: DisplaySettings) async {
        for draft in drafts { await addEvent(draft, settings: settings) }
    }

    func addEvent(_ draft: EventDraft, settings: DisplaySettings) async {
        personalEvents?.add(draft)
        if draft.repeats == .never { go(to: draft.date) }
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
        detailedItem = nil
    }

    func select(_ item: CalendarItem, on day: MonthGridDay) {
        selected = day
        selectedItem = item
    }

    func showDetails(of item: CalendarItem, on day: MonthGridDay) {
        select(item, on: day)
        detailedItem = DetailedItem(item: item, day: day.bikramSambat)
    }

    func showItemToOpen() {
        guard let item = itemToOpen, let selected else { return }
        itemToOpen = nil
        showDetails(of: item, on: selected)
    }

    func clear(_ item: CalendarItem) {
        if selectedItem == item { selectedItem = nil }
    }

    func showsDetails(of item: CalendarItem, on day: MonthGridDay) -> Bool {
        detailedItem == DetailedItem(item: item, day: day.bikramSambat)
    }

    func hideDetails() {
        detailedItem = nil
    }

    func showToday(now: Date) {
        hideDetails()
        selectedItem = nil
        grid.showToday(now: now)
        selected = Self.todayCell(in: grid)
    }

    func isSelected(_ day: MonthGridDay) -> Bool {
        selected?.bikramSambat == day.bikramSambat
    }

    func fillsAsHoliday(_ day: MonthGridDay) -> Bool {
        showsHolidays && day.isNationwideHoliday
    }

    func chips(for day: MonthGridDay, settings: DisplaySettings) -> (shown: [CalendarChip], more: Int) {
        Performance.signposter.emitEvent("Day chips")
        var chips = observanceChips(for: day, settings: settings) + eventChips(for: day) { _ in true }
        // The details popover needs its chip on screen to point at.
        if let index = chips.firstIndex(where: { $0.item.map { showsDetails(of: $0, on: day) } ?? false }), index >= Self.chipLimit {
            chips.insert(chips.remove(at: index), at: Self.chipLimit - 1)
        }
        return (Array(chips.prefix(Self.chipLimit)), max(0, chips.count - Self.chipLimit))
    }

    func allDayChips(for day: MonthGridDay, settings: DisplaySettings) -> [CalendarChip] {
        observanceChips(for: day, settings: settings, ownEvents: { $0.time == nil }) + eventChips(for: day, where: \.isAllDay)
    }

    private func eventChips(for day: MonthGridDay, where include: (AppleCalendarEvent) -> Bool) -> [CalendarChip] {
        (appleCalendar?.events(on: day.gregorian) ?? []).filter(include).map {
            CalendarChip(title: $0.title, kind: .appleCalendar($0.color), item: .apple($0))
        }
    }

    private func observanceChips(
        for day: MonthGridDay, settings: DisplaySettings, ownEvents include: (PersonalEvent) -> Bool = { _ in true }
    ) -> [CalendarChip] {
        var chips: [CalendarChip] = []
        if day.bikramSambat.day == 1 {
            let month = BikramSambatDate.monthName(day.bikramSambat.month, style: settings.monthNames)
            chips.append(CalendarChip(title: Strings.monthBegins(month), kind: .monthStart))
        }
        if showsFestivals {
            chips += day.festivals.map { CalendarChip(title: $0.name(style: settings.monthNames), kind: .festival, item: .festival($0)) }
        }
        if fillsAsHoliday(day) {
            chips.append(CalendarChip(
                title: Strings.publicHoliday(.nationwide, monthNames: settings.monthNames), kind: .publicHoliday, item: .publicHoliday
            ))
        }
        chips += (personalEvents?.events(on: day.bikramSambat) ?? []).filter(include).map {
            CalendarChip(title: $0.title, kind: .personalEvent, item: .personal($0))
        }
        return chips
    }

    func gregorianLabel(for day: MonthGridDay, settings: DisplaySettings) -> String {
        let number = settings.digits.format(day.gregorian.day)
        guard day.gregorian.day == 1 || day.bikramSambat.day == 1 else { return number }
        return "\(GregorianDate.monthName(day.gregorian.month).prefix(3)) \(number)"
    }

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

extension CalendarWindowModel {
    /// The mark on a day in Year view, or nil when the filters hide it.
    func yearMark(for day: CalendarYearDay) -> ObservanceKind? {
        if showsHolidays, day.isPublicHoliday { return .publicHoliday }
        return showsFestivals && day.isFestival ? .festival : nil
    }

    func open(_ date: BikramSambatDate) {
        viewMode = .month
        go(to: date)
    }

    func open(_ item: CalendarItem, on date: BikramSambatDate) {
        open(date)
        itemToOpen = item
    }

    func open(_ month: MonthGridMonth) {
        show(month)
        viewMode = .month
    }

    /// Shows `month` with the same day selected, or its last day when it is shorter.
    private func show(_ month: MonthGridMonth) {
        let day = shownDay?.bikramSambat.day ?? 1
        grid.show(month)
        if let target = shownDays.last(where: { $0.bikramSambat.day <= day }) { select(target) }
    }
}
