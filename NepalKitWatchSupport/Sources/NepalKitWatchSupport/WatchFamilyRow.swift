// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// A clock on the Watch's Family page.
public struct WatchFamilyRow: Hashable, Sendable, Identifiable {
    public let id: String
    public let city: String
    /// "१४:५६".
    public let time: String
    /// "Tomorrow" or "Yesterday" when their day differs from Nepal's.
    public let dayNote: String?
    /// Whether they're awake now, between 8 AM and 10 PM.
    public let isAwake: Bool
    /// "Sydney, 14:56, tomorrow", for VoiceOver.
    public let spoken: String

    /// Kathmandu, then each person, at `now`.
    public static func rows(for people: [WatchPerson], now: Date, settings: DisplaySettings) -> [WatchFamilyRow] {
        let kathmandu = WatchPerson(name: WatchDayCopy.kathmandu, city: WatchDayCopy.kathmandu, timeZone: .nepal)
        return ([kathmandu] + people).enumerated().map { index, person in
            let time = { settings.digits.formatTime(now, in: person.timeZone, showsSeconds: false) }
            let note = dayNote(for: person.timeZone, now: now)
            let city = person.city.isEmpty ? person.name : person.city
            let spoken = [city, DigitScript.latin.formatTime(now, in: person.timeZone, showsSeconds: false), note?.lowercased()]
            return WatchFamilyRow(
                id: "\(index)-\(person.timeZone.identifier)", city: city, time: time(), dayNote: note,
                isAwake: CallWindow.isAwake(at: now, in: person.timeZone),
                spoken: spoken.compactMap(\.self).joined(separator: ", ")
            )
        }
    }

    /// "Call window 13:45 to 16:45" in Nepal Time, when everyone is awake today;
    /// nil with nobody added.
    public static func callWindow(for people: [WatchPerson], now: Date, settings: DisplaySettings) -> String? {
        guard !people.isEmpty, let today = GregorianDate.today(now: now, timeZone: .nepal) else { return nil }
        guard let window = CallWindow.best(on: today, in: .nepal, zones: [.nepal] + people.map(\.timeZone)) else {
            return WatchDayCopy.noCallWindow
        }
        let time = { settings.digits.formatTime($0, in: .nepal, showsSeconds: false) }
        return WatchDayCopy.callWindow(from: time(window.start), to: time(window.end))
    }

    private static func dayNote(for zone: TimeZone, now: Date) -> String? {
        guard let theirs = GregorianDate.today(now: now, timeZone: zone), let ours = GregorianDate.today(now: now, timeZone: .nepal),
              theirs != ours
        else { return nil }
        return theirs > ours ? WatchDayCopy.tomorrow : WatchDayCopy.yesterday
    }
}
