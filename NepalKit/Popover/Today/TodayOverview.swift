// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore

/// A day in the popover's Coming up list.
struct ComingUpItem: Hashable {
    let date: BikramSambatDate
    let gregorian: GregorianDate
    let title: String
    let kind: ObservanceKind
    let daysAway: Int
}

/// What the popover's Today tab says about one day. It changes once a day,
/// so the parts that tick with the clock are separate functions.
struct TodayOverview {
    let date: BikramSambatDate
    let gregorian: GregorianDate
    let observances: TodayObservances
    let facts: CalendarDayFacts?
    let panchang: DayPanchang?

    static let comingUpCount = 3
    static let comingUpHorizon = 400

    private let dataset: CalendarDataset
    private let festivals: FestivalCalendar
    private let holidays: PublicHolidayCalendar

    /// `panchang` is the one in force (see `NewDayStart`); it defaults to the date's own.
    init?(
        _ date: BikramSambatDate, settings: DisplaySettings, dataset: CalendarDataset = AppData.dataset,
        festivals: FestivalCalendar = .panchanga, holidays: PublicHolidayCalendar = .gazette,
        panchang: DayPanchang? = nil
    ) {
        guard let gregorian = GregorianDate(date, in: dataset) else { return nil }
        self.date = date
        self.gregorian = gregorian
        self.dataset = dataset
        self.festivals = festivals
        self.holidays = holidays
        observances = TodayObservances(date, festivals: festivals, holidays: holidays)
        facts = CalendarDayFacts(date, settings: settings, dataset: dataset)
        self.panchang = panchang ?? DayPanchang(date, in: dataset)
    }

    func title(settings: DisplaySettings) -> String {
        date.formatted(settings, includesYear: false)
    }

    func subtitle(settings: DisplaySettings) -> String {
        "\(settings.digits.format(date.year)) BS \(Strings.weekdaySeparator) \(gregorian.formatted(digits: settings.digits))"
    }

    /// "Waxing" or "Waning", with the lunar month.
    func tithiDetail(settings: DisplaySettings) -> String? {
        guard let panchang else { return nil }
        let phase = panchang.tithi.paksha == .shukla ? Strings.waxing : Strings.waning
        return "\(panchang.lunarMonth.name(style: settings.monthNames)) \(Strings.weekdaySeparator) \(phase)"
    }

    /// The next month starts, festivals and nationwide holidays after today,
    /// one item per day. Days past the dataset are not searched.
    func comingUp(settings: DisplaySettings) -> [ComingUpItem] {
        var items: [ComingUpItem] = []
        var day = gregorian
        for daysAway in 1 ... Self.comingUpHorizon {
            guard items.count < Self.comingUpCount,
                  let next = day.advanced(byDays: 1), let bs = BikramSambatDate(next, in: dataset)
            else { break }
            day = next
            if let item = item(on: bs, gregorian: next, daysAway: daysAway, settings: settings) {
                items.append(item)
            }
        }
        return items
    }

    private func item(on bs: BikramSambatDate, gregorian: GregorianDate, daysAway: Int, settings: DisplaySettings) -> ComingUpItem? {
        let isHoliday = holidays.isNationwideHoliday(bs)
        let names = holidays.observances(on: bs, festivals: festivals)
            .filter { $0.kind == .festival || isHoliday }
            .map { $0.name(style: settings.monthNames) }
        if !names.isEmpty {
            let title = names.joined(separator: ", ")
            return ComingUpItem(date: bs, gregorian: gregorian, title: title, kind: isHoliday ? .publicHoliday : .festival, daysAway: daysAway)
        }
        if bs.day == 1 {
            let title = Strings.monthBegins(BikramSambatDate.monthName(bs.month, style: settings.monthNames))
            return ComingUpItem(date: bs, gregorian: gregorian, title: title, kind: .monthStart, daysAway: daysAway)
        }
        return nil
    }

    /// The card's last lines: today's festivals, then at night the countdown.
    func cardFootnote(countdown: String?, settings: DisplaySettings) -> String? {
        let lines = [observances.line(monthNames: settings.monthNames), countdown].compactMap { $0 }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    /// Sunrise and sunset with Latin digits, for VoiceOver.
    func spokenSunTimes(monthNames: MonthNameStyle) -> String? {
        CalendarDayFacts(date, settings: DisplaySettings(digits: .latin, monthNames: monthNames), dataset: dataset)
            .map { Strings.sunTimes(sunrise: $0.sunrise, sunset: $0.sunset) }
    }

    static func spokenItem(_ item: ComingUpItem, monthNames: MonthNameStyle) -> String {
        let latin = DisplaySettings(digits: .latin, monthNames: monthNames)
        return [
            item.title, SpokenDate.bikramSambat(item.date, monthNames: monthNames),
            itemDetail(item, settings: latin), Strings.daysAway(item.daysAway, digits: .latin),
        ].joined(separator: ", ")
    }

    static func itemDetail(_ item: ComingUpItem, settings: DisplaySettings) -> String {
        let prefix: String? = switch item.kind {
        case _ where item.daysAway == 1: Strings.tomorrowLabel
        case .publicHoliday: Strings.publicHoliday(.nationwide, monthNames: .transliterated)
        case .festival: Strings.festivalLabel
        case .monthStart, .appleCalendar, .personalEvent: nil
        }
        let weekday = item.gregorian.weekday.flatMap { BikramSambatDate.shortWeekdayName($0, style: settings.monthNames) }
        let date = [weekday, settings.digits.format(item.gregorian.day), String(GregorianDate.monthName(item.gregorian.month).prefix(3))]
            .compactMap { $0 }.joined(separator: " ")
        return [prefix, date].compactMap { $0 }.joined(separator: " \(Strings.weekdaySeparator) ")
    }

    /// After 6 PM in the zone today follows, the time left until the next date begins.
    static func nightCountdown(
        now: Date, timeZone: TimeZone, today: BikramSambatDate, settings: DisplaySettings,
        dataset: CalendarDataset = AppData.dataset
    ) -> String? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard calendar.component(.hour, from: now) >= 18,
              let midnight = timeZone.nextMidnight(after: now),
              let tomorrow = GregorianDate(today, in: dataset)?.advanced(byDays: 1).flatMap({ BikramSambatDate($0, in: dataset) })
        else { return nil }
        let name = tomorrow.day == 1
            ? BikramSambatDate.monthName(tomorrow.month, style: settings.monthNames)
            : tomorrow.formatted(settings, includesYear: false)
        let minutes = max(0, Int(midnight.timeIntervalSince(now) / 60))
        return Strings.beginsAtMidnight(name, hours: minutes / 60, minutes: minutes % 60, digits: settings.digits)
    }

    func copy(settings: DisplaySettings, to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        pasteboard.setString(date.formatted(settings), forType: .string)
    }
}
