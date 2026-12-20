// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore
@testable import NepalKitMCP

struct DateToolsTests {
    private let dataset = CalendarDataset.v2

    @Test func newYearIsBaisakhFirstWithItsFestival() throws {
        let result = try DateTools.adToBS("2026-04-14", dataset: dataset)
        #expect(result.bs.formatted == "1 Baisakh 2083")
        #expect(result.bs.date == "2083-01-01")
        #expect(result.weekday == "Tuesday")
        #expect(result.festivals == ["Nepali New Year"])
        #expect(result.provisional == nil)
    }

    @Test func bsNewYearConvertsBack() throws {
        #expect(try DateTools.bsToAD("2083-01-01", dataset: dataset).ad.date == "2026-04-14")
    }

    @Test func aPlainDayHasItsWeekday() throws {
        let result = try DateTools.adToBS("2026-11-27", dataset: dataset)
        #expect(result.bs.formatted == "11 Mangsir 2083")
        #expect(result.weekday == "Friday")
    }

    @Test func theFirstSupportedDay() throws {
        #expect(try DateTools.adToBS("1918-04-13", dataset: dataset).bs.formatted == "1 Baisakh 1975")
    }

    @Test func theLastSupportedDayIsProvisional() throws {
        let result = try DateTools.bsToAD("2084-12-30", dataset: dataset)
        #expect(result.ad.date == "2028-04-12")
        #expect(result.provisional == true)
        #expect(result.note == "2084 BS is a provisional projection, not yet in the official Nepali Patro.")
    }

    @Test func otherSeparatorsAreAccepted() throws {
        #expect(try DateTools.bsToAD("2083/01/01", dataset: dataset).ad.date == "2026-04-14")
        #expect(try DateTools.bsToAD("2083.1.1", dataset: dataset).ad.date == "2026-04-14")
    }

    @Test(arguments: [
        ("2083-01-32", "Baisakh 2083 BS has 31 days; day 32 does not exist."),
        ("2083-13-01", "BS month must be 1 (Baisakh) through 12 (Chaitra); got 13."),
        ("2090-01-01", "2090 BS is outside the supported range, 1975–2084 BS (1918-04-13 to 2028-04-12 AD)."),
        ("", "Missing 'date'. Pass it as YYYY-MM-DD."),
        ("Baisakh 1", "Couldn't read 'Baisakh 1'. Pass the date as YYYY-MM-DD, for example 2083-01-01."),
        ("2083--01-01", "Couldn't read '2083--01-01'. Pass the date as YYYY-MM-DD, for example 2083-01-01."),
        ("2083-01-01-", "Couldn't read '2083-01-01-'. Pass the date as YYYY-MM-DD, for example 2083-01-01."),
        ("2083-01/01", "Couldn't read '2083-01/01'. Pass the date as YYYY-MM-DD, for example 2083-01-01."),
        ("+2083-01-01", "Couldn't read '+2083-01-01'. Pass the date as YYYY-MM-DD, for example 2083-01-01."),
    ])
    func bsErrors(input: String, message: String) {
        #expect(throws: ToolError(message: message)) {
            try DateTools.bsToAD(input, dataset: dataset)
        }
    }

    @Test(arguments: [
        ("2030-01-01", "2030-01-01 AD is outside the supported range, 1975–2084 BS (1918-04-13 to 2028-04-12 AD)."),
        ("2026-02-30", "2026-02-30 is not a real Gregorian date."),
        ("-0500-03-01", "Couldn't read '-0500-03-01'. Pass the date as YYYY-MM-DD, for example 2083-01-01."),
    ])
    func adErrors(input: String, message: String) {
        #expect(throws: ToolError(message: message)) {
            try DateTools.adToBS(input, dataset: dataset)
        }
    }

    @Test func surroundingWhitespaceAndNewlinesAreIgnored() throws {
        #expect(try DateTools.bsToAD(" 2083-01-01\n", dataset: dataset).ad.date == "2026-04-14")
    }

    @Test func aMonthTheTableDoesNotKnowIsAnErrorNotACrash() {
        let partial = CalendarDataset(
            version: "partial",
            years: [2083: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 0]],
            anchorBikramSambat: BikramSambatDate(year: 2083, month: 1, day: 1),
            anchorGregorian: GregorianDate(year: 2026, month: 4, day: 14),
            supportedRange: 2083 ... 2083
        )
        #expect(throws: ToolError(message: "Couldn't convert 2083-12-01 BS.")) {
            try DateTools.bsToAD("2083-12-01", dataset: partial)
        }
    }

    @Test func festivalYearsAreDescribedFromTheCalendars() {
        #expect(Tool.describeYears([]) == "no year yet")
        #expect(Tool.describeYears([2083]) == "2083 BS only")
        #expect(Tool.describeYears([2084, 2083, 2085]) == "2083, 2084 and 2085 BS")
        let description = Tool.all(dataset: dataset)[0].description
        #expect(description.contains("festivals/public holidays for 2083 BS only"))
    }

    @Test func aMissingDateArgumentIsAToolError() {
        #expect(throws: ToolError(message: "Missing 'date'. Pass it as YYYY-MM-DD.")) {
            try DateTools.adToBS(nil, dataset: dataset)
        }
    }

    @Test func everyYearsFirstAndLastMonthRoundTrips() throws {
        for year in dataset.supportedRange {
            let lengths = try #require(dataset.monthLengths(for: year))
            for month in [1, 12] {
                for day in [1, lengths[month - 1]] {
                    let bs = ISODate.string(year: year, month: month, day: day)
                    let ad = try DateTools.bsToAD(bs, dataset: dataset).ad.date
                    #expect(try DateTools.adToBS(ad, dataset: dataset).bs.date == bs)
                }
            }
        }
    }

    @Test func onlyProvisionalYearsAreFlagged() throws {
        for year in dataset.supportedRange {
            let result = try DateTools.bsToAD(ISODate.string(year: year, month: 1, day: 1), dataset: dataset)
            #expect((result.provisional == true) == dataset.provisionalYears.contains(year), "year \(year)")
        }
    }

    @Test func todayFollowsNepalMidnight() throws {
        let midnightUTC = try DateTools.todayBS(now: UTCDateFixture.utc(2026, 11, 27, 0, 0), dataset: dataset)
        #expect(midnightUTC.bs.formatted == "11 Mangsir 2083")
        #expect(midnightUTC.timeZone == "Nepal Time (UTC+05:45)")

        let nepalMidnight = try DateTools.todayBS(now: UTCDateFixture.utc(2026, 11, 26, 18, 15), dataset: dataset)
        #expect(nepalMidnight.bs.formatted == "11 Mangsir 2083")

        let minuteBefore = try DateTools.todayBS(now: UTCDateFixture.utc(2026, 11, 26, 18, 14), dataset: dataset)
        #expect(minuteBefore.bs.formatted == "10 Mangsir 2083")
    }
}
