// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// Nepal Time for the circular complication, one timeline entry a minute so
/// it can be written in Devanagari digits.
public enum WatchNepalTime {
    /// `now`, then the start of each following minute, `count` dates in all.
    public static func minuteDates(from now: Date, count: Int = 180) -> [Date] {
        let start = (now.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60
        return [now] + (1 ..< max(1, count)).map { Date(timeIntervalSinceReferenceDate: start + Double($0) * 60) }
    }

    /// "०९:४१".
    public static func text(at date: Date, settings: DisplaySettings) -> String {
        settings.digits.formatTime(date, in: .nepal, showsSeconds: false)
    }

    /// "09:41 in Nepal".
    public static func spoken(at date: Date) -> String {
        WatchDayCopy.nepalTimeSpoken(DigitScript.latin.formatTime(date, in: .nepal, showsSeconds: false))
    }
}
