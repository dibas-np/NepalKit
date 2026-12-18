// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation
import SwiftData
import SwiftUI

@MainActor
@Observable
final class FamilyClocksModel {
    private(set) var members: [FamilyMember] = []
    private let container: ModelContainer

    private var context: ModelContext { container.mainContext }

    init(container: ModelContainer) {
        self.container = container
        reload()
        Task { [weak self] in
            for await _ in LocalStore.remoteChanges() {
                guard let self else { return }
                mergeDuplicates()
            }
        }
    }

    func add(name: String, city: String, timeZone: TimeZone) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        context.insert(FamilyMember(name: trimmed.isEmpty ? city : trimmed, city: city, timeZone: timeZone,
                                    order: (members.map(\.order).max() ?? -1) + 1))
        save()
    }

    func delete(_ member: FamilyMember) {
        context.delete(member)
        save()
    }

    func move(from source: IndexSet, to destination: Int) {
        var reordered = members
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, member) in reordered.enumerated() { member.order = index }
        save()
    }

    func bestWindow(now: Date, reference: TimeZone) -> DateInterval? {
        guard !members.isEmpty, let today = GregorianDate.today(now: now, timeZone: reference) else { return nil }
        return CallWindow.best(on: today, in: reference, zones: [reference] + members.map(\.timeZone))
    }

    static func windowText(_ window: DateInterval, in reference: TimeZone) -> String {
        let style = Date.FormatStyle(date: .omitted, time: .shortened, timeZone: reference)
        return Strings.callWindowRange(from: window.start.formatted(style), to: window.end.formatted(style))
    }

    static func clock(for zone: TimeZone, now: Date, reference: TimeZone) -> (time: String, day: String?) {
        let time = now.formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: zone))
        guard let theirs = GregorianDate.today(now: now, timeZone: zone), let ours = GregorianDate.today(now: now, timeZone: reference),
              let offset = ours.days(until: theirs), offset != 0
        else { return (time, nil) }
        return (time, offset > 0 ? Strings.tomorrowLabel : Strings.yesterdayLabel)
    }

    static func offset(of zone: TimeZone, from reference: TimeZone, at now: Date) -> String {
        let minutes = (zone.secondsFromGMT(for: now) - reference.secondsFromGMT(for: now)) / 60
        let sign = minutes < 0 ? "\u{2212}" : "+"
        let magnitude = abs(minutes)
        return "\(sign)\(magnitude / 60):\((magnitude % 60).formatted(.number.precision(.integerLength(2))))"
    }

    static func dayFraction(_ instant: Date, on day: GregorianDate, in reference: TimeZone) -> Double? {
        guard let start = CalendarTimeLayout.midnight(day, in: reference),
              let end = day.advanced(byDays: 1).flatMap({ CalendarTimeLayout.midnight($0, in: reference) })
        else { return nil }
        return min(1, max(0, instant.timeIntervalSince(start) / end.timeIntervalSince(start)))
    }

    static func city(of zone: TimeZone) -> String {
        guard zone.identifier.contains("/") else {
            return zone.secondsFromGMT() == TimeZone.nepal.secondsFromGMT() ? Strings.kathmandu : zone.identifier
        }
        return zone.identifier.split(separator: "/").last.map { String($0).replacing("_", with: " ") } ?? zone.identifier
    }

    private func save() {
        context.saveOrLog()
        reload()
    }

    private func reload() {
        members = (try? context.fetch(FetchDescriptor<FamilyMember>(sortBy: [SortDescriptor(\.order)]))) ?? []
    }

    func mergeDuplicates() {
        reload()
        var seen = Set<[String]>()
        let duplicates = members.sorted { $0.createdAt < $1.createdAt }.filter { member in
            !seen.insert([member.name, member.city, member.timeZoneIdentifier]).inserted
        }
        guard !duplicates.isEmpty else { return }
        duplicates.forEach(context.delete)
        save()
    }
}
