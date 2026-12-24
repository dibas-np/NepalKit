import Foundation
import Testing
import NepalKitCore

struct ExportedDataTests {
    struct Pair: Decodable {
        let bs: [Int]
        let ad: [Int]
    }

    struct Calendar: Decodable {
        let version: String
        let supportedRange: [Int]
        let provisionalYears: Set<Int>
        let anchor: Pair
        let monthLengths: [String: [Int]]
    }

    struct Conformance: Decodable {
        let version: String
        let convert: [Pair]
        let invalidBS: [[Int]]
        let invalidAD: [[Int]]
        let format: [Formatted]
    }

    struct Formatted: Decodable {
        let bs: [Int]
        let digits: DigitScript
        let names: String
        let text: String
    }

    struct Names: Decodable {
        let months: [String: [String]]
        let weekdays: [String: [String]]
        let longWeekdays: [String: [String]]
        let shortWeekdays: [String: [String]]
        let monthSpellings: [[String]]
    }

    struct Observances: Decodable {
        let festivalYears: Set<Int>
        let festivals: [ExportedFestival]
        let publicHolidayYears: Set<Int>
        let publicHolidays: [ExportedHoliday]
    }

    struct ExportedFestival: Decodable {
        let bs: [Int]
        let ne: String
        let en: String
        let kind: String
        let source: String
    }

    struct ExportedHoliday: Decodable {
        let bs: [Int]
        let scope: String
        let ne: String
        let en: String
    }

    static let styles: [String: MonthNameStyle] = ["en": .transliterated, "ne": .nepali]

    static func load<T: Decodable>(_ name: String) throws -> T {
        let package = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try JSONDecoder().decode(T.self, from: Data(contentsOf: package.appendingPathComponent("Data/\(name)")))
    }

    static func bs(_ parts: [Int]) -> BikramSambatDate { BikramSambatDate(year: parts[0], month: parts[1], day: parts[2]) }
    static func ad(_ parts: [Int]) -> GregorianDate { GregorianDate(year: parts[0], month: parts[1], day: parts[2]) }

    @Test func calendarMatchesTheBundledDataset() throws {
        let calendar: Calendar = try Self.load("calendar-v2.json")
        let dataset = CalendarDataset.v2

        #expect(calendar.version == dataset.version)
        #expect(calendar.supportedRange == [dataset.supportedRange.lowerBound, dataset.supportedRange.upperBound])
        #expect(calendar.provisionalYears == dataset.provisionalYears)
        #expect(Self.bs(calendar.anchor.bs) == dataset.anchorBikramSambat)
        #expect(Self.ad(calendar.anchor.ad) == dataset.anchorGregorian)
        #expect(calendar.monthLengths == Dictionary(uniqueKeysWithValues: dataset.years.map { ("\($0)", $1) }))
    }

    @Test func conversionsMatchTheConformanceCases() throws {
        let cases: Conformance = try Self.load("conformance.json")

        #expect(cases.version == CalendarDataset.v2.version)
        #expect(cases.convert.count > CalendarDataset.v2.years.count * 24)
        for pair in cases.convert {
            let bs = Self.bs(pair.bs)
            let ad = Self.ad(pair.ad)
            #expect(GregorianDate(bs, in: .v2) == ad)
            #expect(BikramSambatDate(ad, in: .v2) == bs)
        }
        for parts in cases.invalidBS { #expect(GregorianDate(Self.bs(parts), in: .v2) == nil, "\(parts)") }
        for parts in cases.invalidAD { #expect(BikramSambatDate(Self.ad(parts), in: .v2) == nil, "\(parts)") }
    }

    @Test func namesAndFormatsMatch() throws {
        let names: Names = try Self.load("names.json")
        let cases: Conformance = try Self.load("conformance.json")

        #expect(names.months == Self.styles.mapValues { BikramSambatDate.monthNames(style: $0) })
        #expect(names.weekdays == Self.styles.mapValues { BikramSambatDate.weekdayNames(style: $0) })
        #expect(names.longWeekdays == Self.styles.mapValues { style in
            (1 ... 7).compactMap { BikramSambatDate.longWeekdayName($0, style: style) }
        })
        #expect(names.shortWeekdays == Self.styles.mapValues { style in
            (1 ... 7).compactMap { BikramSambatDate.shortWeekdayName($0, style: style) }
        })
        #expect(names.monthSpellings == BikramSambatDate.monthSpellings)
        #expect(cases.format.count == 48)
        for formatted in cases.format {
            let settings = DisplaySettings(digits: formatted.digits, monthNames: try #require(Self.styles[formatted.names]))
            #expect(Self.bs(formatted.bs).formatted(settings) == formatted.text)
        }
    }

    @Test func monthSpellingsAreUniqueLowercaseAndNormalized() {
        let canonical = MonthNameStyle.allCases.flatMap { BikramSambatDate.monthNames(style: $0) }.map { $0.lowercased() }
        let spellings = BikramSambatDate.monthSpellings.flatMap(\.self)

        #expect(BikramSambatDate.monthSpellings.count == 12)
        #expect(Set(canonical + spellings).count == canonical.count + spellings.count)
        for name in spellings {
            #expect(Array(name.unicodeScalars) == Array(name.lowercased().precomposedStringWithCanonicalMapping.unicodeScalars))
        }
    }

    @Test func festivalsMatch() throws {
        let exported: Observances = try Self.load("observances.json")
        let calendar = FestivalCalendar.panchanga
        let byDay = Dictionary(grouping: exported.festivals) { Self.bs($0.bs) }

        #expect(exported.festivalYears == calendar.years)
        #expect(Set(byDay.keys) == Set(calendar.allEntries.map(\.day)))
        for (day, festivals) in calendar.allEntries {
            #expect(byDay[day]?.map { [$0.ne, $0.en, $0.kind, $0.source] }
                == festivals.map { [$0.nepali, $0.english, "\($0.kind)", "\($0.source)"] })
        }
    }

    @Test func publicHolidaysMatch() throws {
        let exported: Observances = try Self.load("observances.json")
        let calendar = PublicHolidayCalendar.gazette
        let byDay = Dictionary(grouping: exported.publicHolidays) { Self.bs($0.bs) }

        #expect(exported.publicHolidayYears == calendar.years)
        #expect(Set(byDay.keys) == Set(calendar.allEntries.map(\.day)))
        for (day, holidays) in calendar.allEntries {
            #expect(byDay[day]?.map { [$0.scope, $0.ne, $0.en] }
                == holidays.map { ["\($0.scope)", $0.nepali, $0.english] })
        }
    }
}
