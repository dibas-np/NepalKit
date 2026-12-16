// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore
import NepalKitStore
import SwiftUI
import WidgetKit

/// A festival to count down to, chosen when the widget is set up.
struct FestivalEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Festival"
    static let defaultQuery = FestivalQuery()

    let id: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(id)") }
}

struct FestivalQuery: EntityQuery {
    func entities(for identifiers: [FestivalEntity.ID]) async throws -> [FestivalEntity] {
        identifiers.map(FestivalEntity.init(id:))
    }

    /// Every festival ahead, by English name, once each.
    func suggestedEntities() async throws -> [FestivalEntity] {
        guard let today = GregorianDate.today(now: .now, timeZone: .nepal) else { return [] }
        let names = UpcomingObservances.next(400, after: today).flatMap(\.festivals).map(\.english)
        var seen: Set<String> = []
        return names.filter { seen.insert($0).inserted }.map(FestivalEntity.init(id:))
    }
}

struct CountdownConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose a Festival"
    static let description = IntentDescription("Days until a festival you choose.")

    @Parameter(title: "Festival")
    var festival: FestivalEntity?
}

struct CountdownEntry: TimelineEntry {
    let date: Date
    let festival: String?
    let countdown: UpcomingObservance?
    let settings: DisplaySettings
}

struct CountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        entry(for: "Maghe Sankranti", at: .now)
    }

    func snapshot(for configuration: CountdownConfiguration, in context: Context) async -> CountdownEntry {
        entry(for: configuration.festival?.id ?? "Maghe Sankranti", at: .now)
    }

    func timeline(for configuration: CountdownConfiguration, in context: Context) async -> Timeline<CountdownEntry> {
        let entry = entry(for: configuration.festival?.id, at: .now)
        let next = SharedSettings.timeZone().nextMidnight(after: entry.date) ?? entry.date.addingTimeInterval(3600)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func entry(for festival: String?, at date: Date) -> CountdownEntry {
        let today = GregorianDate.today(now: date, timeZone: SharedSettings.timeZone())
        let countdown = festival.flatMap { name in today.flatMap { UpcomingObservances.countdown(to: name, from: $0) } }
        return CountdownEntry(date: date, festival: festival, countdown: countdown, settings: SharedSettings.display())
    }
}

struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "NepalKitCountdown", intent: CountdownConfiguration.self, provider: CountdownProvider()) { entry in
            CountdownWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(entry.countdown.map { AppLink.calendar($0.date).url })
        }
        .configurationDisplayName(WidgetCopy.countdownName)
        .description(WidgetCopy.countdownDescription)
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct CountdownWidgetView: View {
    let entry: CountdownEntry

    var body: some View {
        if let countdown = entry.countdown {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.settings.digits.format(countdown.daysAway))
                    .font(.largeTitle)
                    .bold()
                    .foregroundStyle(.red)
                Text(WidgetCopy.daysUntil(countdown.daysAway))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(countdown.festivals.first { $0.english == entry.festival }?.name(style: entry.settings.monthNames) ?? entry.festival ?? "")
                    .font(.headline)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Text("\(countdown.date.formatted(entry.settings)) · \(countdown.gregorian.formatted(digits: entry.settings.digits))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            Text(entry.festival == nil ? WidgetCopy.chooseFestival : WidgetCopy.beyondRange)
                .font(.caption)
        }
    }
}

#Preview(as: .systemSmall) {
    CountdownWidget()
} timeline: {
    CountdownEntry(date: .now, festival: "Maghe Sankranti",
                   countdown: GregorianDate.today(now: .now).flatMap { UpcomingObservances.countdown(to: "Maghe Sankranti", from: $0) },
                   settings: DisplaySettings(digits: .devanagari, monthNames: .nepali))
}
