// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct TodayDestination: View {
    let clock: ClockModel
    let settings: DisplaySettings
    let newDayStart: NewDayStart
    let dataset: CalendarDataset
    let openCalendar: () -> Void
    var ask: AskModel?
    var show: (BikramSambatDate) -> Void = { _ in }
    var isActive = true
    var appleCalendar: AppleCalendarModel?
    var personalEvents: PersonalEventsModel?
    var openEvent: (CalendarItem, BikramSambatDate) -> Void = { _, _ in }

    var body: some View {
        TimelineView(SunriseSchedule()) { context in
            if let today = clock.todayBSDate(in: dataset),
               let overview = TodayOverview(
                today, settings: settings, dataset: dataset,
                panchang: newDayStart.panchang(for: today, now: max(context.date, .now), in: dataset)
               ) {
                GlassEffectContainer(spacing: 2) {
                    TodayOverviewContent(
                        clock: clock, overview: overview, settings: settings, dataset: dataset, openCalendar: openCalendar,
                        ask: ask, show: show, isActive: isActive, appleCalendar: appleCalendar,
                        personalEvents: personalEvents, openEvent: openEvent
                    )
                }
            } else {
                RangeBoundaryView(clock: clock, settings: settings, dataset: dataset)
            }
        }
    }
}

private struct TodayOverviewContent: View {
    let clock: ClockModel
    let overview: TodayOverview
    let settings: DisplaySettings
    let dataset: CalendarDataset
    let openCalendar: () -> Void
    let ask: AskModel?
    let show: (BikramSambatDate) -> Void
    let isActive: Bool
    let appleCalendar: AppleCalendarModel?
    let personalEvents: PersonalEventsModel?
    let openEvent: (CalendarItem, BikramSambatDate) -> Void
    @State private var events: [MonthGridEvent] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TodayDateCard(clock: clock, overview: overview, settings: settings, dataset: dataset)
            HStack(alignment: .top, spacing: 10) {
                NepalTimeTile(clock: clock, digits: settings.digits)
                TithiTile(overview: overview, settings: settings)
            }
            .fixedSize(horizontal: false, vertical: true)
            if let facts = overview.facts {
                Label(Strings.sunTimes(sunrise: facts.sunrise, sunset: facts.sunset), systemImage: Symbols.sunrise.rawValue)
                    .font(.callout)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassEffect(in: .rect(cornerRadius: 14))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(overview.spokenSunTimes(monthNames: settings.monthNames) ?? "")
            }
            TodayEventList(
                events: events, settings: settings,
                open: { openEvent($0, overview.date) }, openDay: { show(overview.date) }
            )
            ComingUpList(items: overview.comingUp(settings: settings), settings: settings)
            if let ask {
                AskSection(ask: ask, settings: settings, show: show)
            }
            HStack {
                Button { WindowPresentation.present(open: openCalendar) } label: {
                    Text(Strings.openCalendarLabel).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .help(Strings.openCalendarHelp)
                Button(Strings.copyTodayLabel, systemImage: Symbols.copy.rawValue) { overview.copy(settings: settings) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .help(Strings.copyTodayHelp)
            }
        }
        .onChange(of: isActive, initial: true) { readEvents() }
        .onChange(of: overview.date) { readEvents() }
        .onChange(of: clock.timeZone) { readEvents() }
        .onChange(of: appleCalendar?.revision) { readEvents() }
        .onChange(of: personalEvents?.revision) { readEvents() }
    }

    private func readEvents() {
        guard isActive else { return }
        events = MonthGridEvent.events(
            on: overview.date, overview.gregorian, in: clock.timeZone, apple: appleCalendar, personal: personalEvents
        )
    }
}

private struct TodayEventList: View {
    let events: [MonthGridEvent]
    let settings: DisplaySettings
    let open: (CalendarItem) -> Void
    let openDay: () -> Void

    private static let limit = 4

    var body: some View {
        if !events.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(Strings.todaysEventsLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(events.prefix(Self.limit)) { event in
                    EventRow(event: event) { open(event.item) }
                }
                if events.count > Self.limit {
                    Button(Strings.moreChips(events.count - Self.limit, digits: settings.digits), action: openDay)
                        .buttonStyle(.link)
                        .font(.caption)
                        .help(Strings.openCalendarHelp)
                }
            }
        }
    }
}

private struct TodayDateCard: View {
    let clock: ClockModel
    let overview: TodayOverview
    let settings: DisplaySettings
    let dataset: CalendarDataset

    var body: some View {
        let countdown = TodayOverview.nightCountdown(
            now: clock.now, timeZone: clock.timeZone, today: overview.date, settings: settings, dataset: dataset
        )
        let spokenCountdown = TodayOverview.nightCountdown(
            now: clock.now, timeZone: clock.timeZone, today: overview.date,
            settings: DisplaySettings(digits: .latin, monthNames: settings.monthNames), dataset: dataset
        )
        DateCard(
            caption: Strings.todayCaption(
                weekday: clock.weekdayString(style: settings.monthNames), isNight: countdown != nil,
                inNepal: clock.timeReference == .nepal
            ),
            title: overview.title(settings: settings),
            subtitle: overview.subtitle(settings: settings),
            footnote: overview.cardFootnote(countdown: countdown, settings: settings)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            SpokenDate.today(
                overview.date, gregorian: overview.gregorian,
                weekday: clock.weekdayString(style: settings.monthNames), monthNames: settings.monthNames,
                festivals: overview.observances.festivals, isPublicHoliday: overview.observances.saysPublicHoliday
            ) + (spokenCountdown.map { ". \($0)" } ?? "")
        )
    }
}

private struct NepalTimeTile: View {
    let clock: ClockModel
    let digits: DigitScript

    var body: some View {
        PopoverTile(label: Strings.nepalTimeLabel) {
            Text(clock.nptTimeString(digits: digits))
                .font(.title2)
                .bold()
                .monospacedDigit()
        } detail: {
            Text(Strings.nepalTimeOffset)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Strings.nepalTimeLabel): \(clock.nptTimeString(digits: .latin))")
    }
}

private struct TithiTile: View {
    let overview: TodayOverview
    let settings: DisplaySettings

    var body: some View {
        if let tithi = overview.panchang?.tithi {
            PopoverTile(label: Strings.tithiLabel) {
                Text(tithi.fullName(style: settings.monthNames))
                    .font(.title3)
                    .bold()
            } detail: {
                Text(overview.tithiDetail(settings: settings) ?? "")
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct PopoverTile<Value: View, Detail: View>: View {
    let label: String
    @ViewBuilder let value: Value
    @ViewBuilder let detail: Detail

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            value
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            detail
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassEffect(in: .rect(cornerRadius: 14))
    }
}

private struct ComingUpList: View {
    let items: [ComingUpItem]
    let settings: DisplaySettings

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(Strings.comingUpLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(items, id: \.self) { item in
                    ComingUpRow(item: item, settings: settings)
                }
            }
        }
    }
}

private struct ComingUpRow: View {
    let item: ComingUpItem
    let settings: DisplaySettings

    var body: some View {
        HStack(spacing: 10) {
            VStack(spacing: 0) {
                Text(BikramSambatDate.monthName(item.date.month, style: settings.monthNames).uppercased())
                    .font(.caption2.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(settings.digits.format(item.date.day))
                    .font(.headline)
            }
            .frame(width: 40, height: 40)
            .observanceGlass(item.kind, opacity: 0.3, in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)
                Text(TodayOverview.itemDetail(item, settings: settings))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Text(Strings.daysAway(item.daysAway, digits: settings.digits))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TodayOverview.spokenItem(item, monthNames: settings.monthNames))
    }
}

private struct RangeBoundaryView: View {
    let clock: ClockModel
    let settings: DisplaySettings
    let dataset: CalendarDataset

    var body: some View {
        let lastYear = dataset.supportedRange.upperBound
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Strings.bsDateUnavailable)
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
                Text(Strings.supportedThrough(lastYear, digits: settings.digits))
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(Strings.bsDateUnavailable). \(Strings.supportedThrough(lastYear, digits: .latin))")

            if let todayAD = clock.today {
                let weekday = clock.weekdayString(style: settings.monthNames)
                HStack(spacing: 4) {
                    Text(todayAD.formatted(digits: settings.digits))
                    if let weekday {
                        Text("\(Strings.weekdaySeparator) \(weekday)")
                    }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(SpokenDate.gregorianAnnouncement(date: todayAD, weekday: weekday))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
