// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// The conversions behind the server's tools.
public enum DateTools {
    /// Converts a Gregorian `YYYY-MM-DD` date to Bikram Sambat.
    public static func adToBS(_ date: String?, dataset: CalendarDataset = .bundled) throws(ToolError) -> ConversionResult {
        let argument = try DateArgument(date)
        let resolved: ResolvedDay
        do {
            resolved = try ResolvedDay(
                GregorianDate(year: argument.year, month: argument.month, day: argument.day),
                in: dataset
            )
        } catch DayResolutionError.invalidCivilDay {
            throw ToolError(message: "\(argument.iso) is not a real Gregorian date.")
        } catch {
            throw ToolError(message: "Couldn't convert \(argument.iso) AD.")
        }
        switch resolved.bikramSambat {
        case .supported(let bikramSambat):
            return describe(bikramSambat, gregorian: resolved.gregorian, dataset: dataset)
        case .beforeSupportedRange, .afterSupportedRange:
            throw ToolError(message: "\(argument.iso) AD is outside the supported range, \(dataset.rangeDescription).")
        }
    }

    /// Converts a Bikram Sambat `YYYY-MM-DD` date to Gregorian, checking the
    /// day against the month's real length.
    public static func bsToAD(_ date: String?, dataset: CalendarDataset = .bundled) throws(ToolError) -> ConversionResult {
        let argument = try DateArgument(date)
        let (year, month, day) = (argument.year, argument.month, argument.day)
        guard dataset.supportedRange.contains(year), let lengths = dataset.monthLengths(for: year) else {
            throw ToolError(message: "\(year) BS is outside the supported range, \(dataset.rangeDescription).")
        }
        guard (1 ... 12).contains(month) else {
            throw ToolError(message: "BS month must be 1 (Baisakh) through 12 (Chaitra); got \(month).")
        }
        let length = lengths[month - 1]
        guard length >= 1 else {
            throw ToolError(message: "Couldn't convert \(argument.iso) BS.")
        }
        guard (1 ... length).contains(day) else {
            let name = BikramSambatDate.monthName(month, style: .transliterated)
            throw ToolError(message: "\(name) \(year) BS has \(length) days; day \(day) does not exist.")
        }
        let bikramSambat = BikramSambatDate(year: year, month: month, day: day)
        guard let gregorian = GregorianDate(bikramSambat, in: dataset) else {
            throw ToolError(message: "Couldn't convert \(argument.iso) BS.")
        }
        return describe(bikramSambat, gregorian: gregorian, dataset: dataset)
    }

    /// Today in Nepal Time.
    public static func todayBS(now: Date = Date(), dataset: CalendarDataset = .bundled) throws(ToolError) -> ConversionResult {
        guard let gregorian = GregorianDate.today(now: now, timeZone: .nepal),
              let bikramSambat = BikramSambatDate(gregorian, in: dataset)
        else {
            throw ToolError(message: "Today is outside the supported range, \(dataset.rangeDescription).")
        }
        var result = describe(bikramSambat, gregorian: gregorian, dataset: dataset)
        result.timeZone = "Nepal Time (UTC+05:45)"
        return result
    }

    private static func describe(
        _ bikramSambat: BikramSambatDate,
        gregorian: GregorianDate,
        dataset: CalendarDataset
    ) -> ConversionResult {
        let weekday = gregorian.weekday
        let provisional = dataset.isProvisional(bikramSambat.year)
        let festivals = FestivalCalendar.panchanga.festivals(on: bikramSambat).map { $0.name(style: .transliterated) }
        let holidays = PublicHolidayCalendar.gazette.holidays(on: bikramSambat).map {
            HolidayPart(nameNepali: $0.nepali, name: $0.english, scope: String(describing: $0.scope))
        }
        return ConversionResult(
            bs: BikramSambatPart(
                date: ISODate.string(year: bikramSambat.year, month: bikramSambat.month, day: bikramSambat.day),
                year: bikramSambat.year,
                month: bikramSambat.month,
                day: bikramSambat.day,
                monthName: BikramSambatDate.monthName(bikramSambat.month, style: .transliterated),
                monthNameNepali: BikramSambatDate.monthName(bikramSambat.month, style: .nepali),
                formatted: bikramSambat.formatted(DisplaySettings(digits: .latin, monthNames: .transliterated)),
                formattedNepali: bikramSambat.formatted(DisplaySettings(digits: .devanagari, monthNames: .nepali))
            ),
            ad: GregorianPart(
                date: ISODate.string(year: gregorian.year, month: gregorian.month, day: gregorian.day),
                year: gregorian.year,
                month: gregorian.month,
                day: gregorian.day,
                formatted: gregorian.formatted(digits: .latin)
            ),
            weekday: weekday.flatMap { BikramSambatDate.weekdayName($0, style: .transliterated) },
            weekdayNepali: weekday.flatMap { BikramSambatDate.weekdayName($0, style: .nepali) },
            provisional: provisional ? true : nil,
            note: provisional
                ? "\(bikramSambat.year) BS is a provisional projection, not yet in the official Nepali Patro."
                : nil,
            festivals: festivals.isEmpty ? nil : festivals,
            publicHolidays: holidays.isEmpty ? nil : holidays,
            timeZone: nil
        )
    }
}
