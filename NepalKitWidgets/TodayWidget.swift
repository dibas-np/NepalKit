// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI
import WidgetKit

/// Today's date, small, or with what's coming up, medium.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NepalKitToday", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(entry.link)
        }
        .configurationDisplayName(WidgetCopy.todayName)
        .description(WidgetCopy.todayDescription)
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TodayWidgetView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let today = entry.today, let gregorian = entry.gregorian {
            HStack(alignment: .top, spacing: 16) {
                TodayDateBlock(entry: entry, today: today, gregorian: gregorian)
                if family == .systemMedium {
                    ComingUpBlock(entry: entry)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            Text(WidgetCopy.beyondRange).font(.caption)
        }
    }
}

private struct TodayDateBlock: View {
    let entry: TodayEntry
    let today: BikramSambatDate
    let gregorian: GregorianDate

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.weekday ?? "")
                .font(.caption)
                .bold()
                .textCase(.uppercase)
                .foregroundStyle(.red)
            Text(entry.settings.digits.format(today.day))
                .font(.largeTitle)
                .bold()
            Text("\(BikramSambatDate.monthName(today.month, style: entry.settings.monthNames)) \(entry.settings.digits.format(today.year))")
                .font(.headline)
            Spacer(minLength: 0)
            Text(gregorian.formatted(digits: entry.settings.digits))
                .font(.caption2)
                .foregroundStyle(.secondary)
            HStack(spacing: 4) {
                Text(WidgetCopy.kathmandu)
                Text(entry.date, style: .time)
                    .environment(\.timeZone, .nepal)
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
}

private struct ComingUpBlock: View {
    let entry: TodayEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(WidgetCopy.comingUp)
                .font(.caption)
                .bold()
                .foregroundStyle(.secondary)
            ForEach(entry.upcoming, id: \.date) { item in
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.festivals.first?.name(style: entry.settings.monthNames) ?? WidgetCopy.publicHoliday)
                        .font(.callout)
                        .lineLimit(1)
                    Text("\(item.date.formatted(entry.settings, includesYear: false)) · \(WidgetCopy.inDays(item.daysAway, digits: entry.settings.digits))")
                        .font(.caption2)
                        .foregroundStyle(item.isPublicHoliday ? .red : .secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(as: .systemMedium) {
    TodayWidget()
} timeline: {
    TodayEntry(date: .now)
}
