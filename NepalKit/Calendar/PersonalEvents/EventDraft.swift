// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

struct EventDraft: Equatable {
    var title = ""
    var date: BikramSambatDate {
        didSet { matchTithiToDate() }
    }
    var repeats: EventRepeat = .never
    var lunarMonth = 1
    var paksha: Paksha = .shukla
    var tithiDay = 1
    var alert: EventAlert = .dayBefore
    var addsToAppleCalendar = false
    var showsOnWatch = true
    var location = ""
    var notes = ""
    var isAllDay = true
    var startMinute = 9 * 60
    var durationMinutes = 60
    var timeZone: TimeZone = .nepal
    /// The alert of an event with a time; `alert` is for all-day ones.
    var alertMinutesBefore: Int? = 10

    static let previewCount = 3

    init(date: BikramSambatDate, title: String = "", repeats: EventRepeat = .never) {
        self.date = date
        self.title = title
        self.repeats = repeats
        matchTithiToDate()
    }

    init(_ event: PersonalEvent) {
        self.init(date: event.date, title: event.title, repeats: event.repeats)
        if let day = event.lunarDay {
            lunarMonth = day.month
            paksha = day.tithi.paksha
            tithiDay = day.tithi.day
        }
        alert = EventAlert(daysBefore: event.alertDaysBefore)
        addsToAppleCalendar = event.showsInAppleCalendar
        showsOnWatch = event.showsOnWatch
        location = event.location
        notes = event.notes
        // The other kind's alert, for when All day is switched: its usual one, or none if this one is off.
        guard let time = event.time else {
            alertMinutesBefore = event.alertDaysBefore == nil ? nil : 10
            return
        }
        alert = event.alertMinutesBefore == nil ? .none : .dayBefore
        isAllDay = false
        startMinute = time.startMinute
        durationMinutes = time.durationMinutes
        timeZone = time.timeZone
        alertMinutesBefore = event.alertMinutesBefore
    }

    static let dayMinutes = 24 * 60

    /// Moving the start keeps the length; an end before the start is on the next day.
    var endMinute: Int {
        get { (startMinute + durationMinutes) % Self.dayMinutes }
        set { durationMinutes = (newValue - startMinute + Self.dayMinutes) % Self.dayMinutes }
    }

    var endsNextDay: Bool { startMinute + durationMinutes >= Self.dayMinutes }

    var lunarDay: LunarDay? {
        Tithi(paksha: paksha, day: tithiDay).flatMap { LunarDay(month: lunarMonth, tithi: $0) }
    }

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    func isValid(in dataset: CalendarDataset = AppData.dataset) -> Bool {
        !trimmedTitle.isEmpty && GregorianDate(date, in: dataset) != nil
    }

    func nextDates(from: BikramSambatDate, in dataset: CalendarDataset = AppData.dataset) -> [BikramSambatDate] {
        repeats.dates(startingOn: date, lunarDay: repeats.followsTheMoon ? lunarDay : nil, from: from,
                      count: Self.previewCount, in: dataset)
    }

    /// Whether a repeating event has fewer dates to show because the supported range ends.
    func datesStopAtRangeEnd(from: BikramSambatDate, in dataset: CalendarDataset = AppData.dataset) -> Bool {
        repeats != .never && nextDates(from: from, in: dataset).count < Self.previewCount
    }

    func makeEvent() -> PersonalEvent {
        let event = PersonalEvent(title: trimmedTitle, date: date)
        update(event)
        return event
    }

    /// Takes what quick add understood and keeps the rest.
    mutating func take(_ parsed: EventDraft) {
        title = parsed.title
        date = parsed.date
        repeats = parsed.repeats
    }

    func update(_ event: PersonalEvent) {
        event.title = trimmedTitle
        event.date = date
        event.repeats = repeats
        event.lunarDay = repeats.followsTheMoon ? lunarDay : nil
        event.time = isAllDay ? nil : EventTime(startMinute: startMinute, durationMinutes: durationMinutes, timeZone: timeZone)
        event.alertDaysBefore = isAllDay ? alert.daysBefore : nil
        event.alertMinutesBefore = isAllDay ? nil : alertMinutesBefore
        event.showsOnWatch = showsOnWatch
        event.showsInAppleCalendar = addsToAppleCalendar
        event.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        event.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private mutating func matchTithiToDate() {
        guard let day = LunarDay(date, in: AppData.dataset) else { return }
        lunarMonth = day.month
        paksha = day.tithi.paksha
        tithiDay = day.tithi.day
    }
}
