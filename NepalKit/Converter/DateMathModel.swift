// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Observation

/// The converter window's date math: the days between two dates, a date plus
/// some days, and an age in Bikram Sambat years.
@MainActor
@Observable
final class DateMathModel {
    enum Mode: String, CaseIterable, Identifiable {
        case between
        case addDays
        case age

        var id: Self { self }

        var title: String {
            switch self {
            case .between: Strings.betweenLabel
            case .addDays: Strings.addDaysLabel
            case .age: Strings.ageLabel
            }
        }
    }

    var mode: Mode = .between
    var from: BikramSambatDate
    var to: BikramSambatDate
    var offset = 30
    private let today: BikramSambatDate

    init(today: BikramSambatDate) {
        self.today = today
        from = today
        let nextNewYear = BikramSambatDate(year: today.year + 1, month: 1, day: 1)
        to = GregorianDate(nextNewYear, in: AppData.dataset) == nil ? today : nextNewYear
    }

    convenience init(now: Date = .now, timeZone: TimeZone = .nepal) {
        self.init(today: BikramSambatDate.today(now: now, timeZone: timeZone, in: AppData.dataset)
            ?? BikramSambatDate(year: AppData.dataset.supportedRange.upperBound, month: 1, day: 1))
    }

    func resetFromToToday() {
        from = today
    }

    /// The answer, and a line under it, or nil when a date is outside the range.
    func result(settings: DisplaySettings) -> (headline: String, detail: String)? {
        switch mode {
        case .between:
            guard let days = DateMath.days(from: from, to: to) else { return nil }
            let weeks = abs(days) / 7
            return (Strings.dayCount(days, digits: settings.digits),
                    Strings.weeksAndDays(weeks: weeks, days: abs(days) % 7, digits: settings.digits))
        case .addDays:
            guard let date = DateMath.adding(offset, to: from), let gregorian = GregorianDate(date, in: AppData.dataset) else { return nil }
            return (date.formatted(settings), gregorian.formatted(digits: settings.digits))
        case .age:
            guard let age = DateMath.age(born: from, on: to) else { return nil }
            return (Strings.ageText(age, digits: settings.digits), Strings.ageDetail(on: to.formatted(settings)))
        }
    }
}
