// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// When everyone is awake, taken as 8 AM to 10 PM wherever each person lives,
/// for the Mac's family clocks and the Watch's Family page.
public enum CallWindow {
    public static let wakeHour = 8
    public static let sleepHour = 22
    /// The step the day is checked in: 15 minutes, since some zones are offset by a quarter hour.
    public static let step: TimeInterval = 15 * 60

    public static func isAwake(at moment: Date, in zone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.hour], from: moment)
        return (wakeHour ..< sleepHour).contains(parts.hour ?? 0)
    }

    /// The longest stretch of `day`, a day in `reference`, when everyone in
    /// `zones` is awake, or nil when they never all are.
    public static func best(on day: GregorianDate, in reference: TimeZone, zones: [TimeZone]) -> DateInterval? {
        guard let start = midnight(day, in: reference),
              let end = day.advanced(byDays: 1).flatMap({ midnight($0, in: reference) })
        else { return nil }
        var best: DateInterval?
        var run: Date?
        for moment in stride(from: start, through: end, by: step) {
            let everyone = moment < end && zones.allSatisfy { isAwake(at: moment, in: $0) }
            if everyone, run == nil { run = moment }
            if !everyone, let begun = run {
                let interval = DateInterval(start: begun, end: moment)
                if interval.duration > (best?.duration ?? 0) { best = interval }
                run = nil
            }
        }
        return best
    }

    /// The waking hours of `zone` across `day` in `reference`, as fractions of the day, for the strip.
    public static func awakeSpans(of zone: TimeZone, on day: GregorianDate, in reference: TimeZone) -> [ClosedRange<Double>] {
        guard let start = midnight(day, in: reference),
              let end = day.advanced(byDays: 1).flatMap({ midnight($0, in: reference) })
        else { return [] }
        let length = end.timeIntervalSince(start)
        var spans: [ClosedRange<Double>] = []
        var run: Double?
        for moment in stride(from: start, through: end, by: step) {
            let fraction = moment.timeIntervalSince(start) / length
            let awake = moment < end && isAwake(at: moment, in: zone)
            if awake, run == nil { run = fraction }
            if !awake, let begun = run {
                spans.append(begun ... fraction)
                run = nil
            }
        }
        return spans
    }

    private static func midnight(_ day: GregorianDate, in zone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
    }
}
