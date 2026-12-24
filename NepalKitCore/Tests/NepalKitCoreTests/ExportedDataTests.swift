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
    }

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
}
