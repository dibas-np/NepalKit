// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore

struct PanchangTests {
    struct Observance: Sendable, CustomTestStringConvertible {
        let name: String
        let date: BikramSambatDate
        let month: Int
        let paksha: Paksha
        let day: Int

        init(_ name: String, _ month: Int, _ day: Int, lunar: Int, _ paksha: Paksha, _ tithiDay: Int) {
            self.name = name
            date = BikramSambatDate(year: 2083, month: month, day: day)
            self.month = lunar
            self.paksha = paksha
            self.day = tithiDay
        }

        var testDescription: String { name }
    }

    /// Festivals the 2083 Panchanga puts on the day whose sunrise falls in their tithi.
    static let sunriseObservances = [
        Observance("Mata Tirtha Aunsi", 1, 4, lunar: 1, .krishna, 15),
        Observance("Akshaya Tritiya", 1, 7, lunar: 1, .shukla, 3),
        Observance("Buddha Jayanti", 1, 18, lunar: 1, .shukla, 15),
        Observance("Guru Purnima", 4, 13, lunar: 3, .shukla, 15),
        Observance("Gathemangal", 4, 26, lunar: 4, .krishna, 14),
        Observance("Nag Panchami", 5, 1, lunar: 4, .shukla, 5),
        Observance("Janai Purnima", 5, 12, lunar: 4, .shukla, 15),
        Observance("Gai Jatra", 5, 13, lunar: 5, .krishna, 1),
        Observance("Krishna Janmashtami", 5, 19, lunar: 5, .krishna, 8),
        Observance("Kushe Aunsi", 5, 26, lunar: 5, .krishna, 15),
        Observance("Teej", 5, 29, lunar: 5, .shukla, 3),
        Observance("Indra Jatra", 6, 9, lunar: 5, .shukla, 14),
        Observance("Jitiya", 6, 18, lunar: 6, .krishna, 8),
        Observance("Ghatasthapana", 6, 25, lunar: 6, .shukla, 1),
        Observance("Maha Navami", 7, 3, lunar: 6, .shukla, 9),
        Observance("Vijaya Dashami", 7, 4, lunar: 6, .shukla, 10),
        Observance("Kag Tihar", 7, 21, lunar: 7, .krishna, 13),
        Observance("Govardhan Puja", 7, 24, lunar: 7, .shukla, 1),
        Observance("Bhai Tika", 7, 25, lunar: 7, .shukla, 2),
        Observance("Chhath", 7, 29, lunar: 7, .shukla, 6),
        Observance("Guru Nanak Jayanti", 8, 8, lunar: 7, .shukla, 15),
        Observance("Bibaha Panchami", 8, 28, lunar: 8, .shukla, 5),
        Observance("Yomari Punhi", 9, 9, lunar: 8, .shukla, 15),
        Observance("Basanta Panchami", 10, 28, lunar: 10, .shukla, 5),
    ]

    /// Festivals kept in the evening, at night or at midday, on the day their
    /// tithi begins: the sunrise tithi is the one before it and ends before
    /// the next sunrise.
    static let laterObservances = [
        Observance("Rishi Panchami", 5, 30, lunar: 5, .shukla, 5),
        Observance("Maha Ashtami", 7, 1, lunar: 6, .shukla, 8),
        Observance("Kojagrat Purnima", 7, 8, lunar: 6, .shukla, 15),
        Observance("Laxmi Puja", 7, 22, lunar: 7, .krishna, 15),
        Observance("Maha Shivaratri", 11, 22, lunar: 11, .krishna, 14),
        Observance("Holi (hill districts)", 12, 7, lunar: 11, .shukla, 15),
    ]

    @Test(arguments: sunriseObservances)
    func sunriseTithiMatchesThePanchanga(_ observance: Observance) throws {
        let day = try #require(DayPanchang(observance.date))
        #expect(day.lunarMonth == LunarMonth(month: observance.month))
        #expect(day.tithi == Tithi(paksha: observance.paksha, day: observance.day))
    }

    @Test(arguments: laterObservances)
    func laterObservancesFallOnTheDayTheirTithiBegins(_ observance: Observance) throws {
        let day = try #require(DayPanchang(observance.date))
        let tomorrow = try #require(GregorianDate(observance.date)?.advanced(byDays: 1).flatMap { BikramSambatDate($0) })
        let next = try #require(DayPanchang(tomorrow))
        let expected = try #require(Tithi(paksha: observance.paksha, day: observance.day))
        #expect(day.lunarMonth == LunarMonth(month: observance.month))
        #expect(day.tithi.number % 30 + 1 == expected.number)
        #expect(day.tithiEnds < next.sunrise)
    }

    @Test(arguments: [
        // The new moon of the total solar eclipse of 8 April 2024.
        (BikramSambatDate(year: 2080, month: 12, day: 26), "2024-04-08T18:21:00Z"),
        (BikramSambatDate(year: 2083, month: 1, day: 4), "2026-04-17T11:52:00Z"),
        (BikramSambatDate(year: 2083, month: 1, day: 18), "2026-05-01T17:23:00Z"),
    ])
    func aunsiAndPurnimaEndAtThePublishedMoonPhase(date: BikramSambatDate, instant: String) throws {
        let day = try #require(DayPanchang(date))
        let published = try Date(instant, strategy: .iso8601)
        #expect([15, 30].contains(day.tithi.number))
        #expect(abs(day.tithiEnds.timeIntervalSince(published)) < 3 * 60)
    }

    @Test(arguments: [
        (BikramSambatDate(year: 2083, month: 1, day: 25), LunarMonth(month: 2)),
        (BikramSambatDate(year: 2083, month: 2, day: 5), LunarMonth(month: 2, isAdhik: true)),
        (BikramSambatDate(year: 2083, month: 2, day: 20), LunarMonth(month: 2, isAdhik: true)),
        (BikramSambatDate(year: 2083, month: 3, day: 10), LunarMonth(month: 2)),
        (BikramSambatDate(year: 2083, month: 3, day: 20), LunarMonth(month: 3)),
    ])
    func twentyEightyThreeRepeatsJestha(date: BikramSambatDate, month: LunarMonth) throws {
        // Krishna, adhik Shukla, adhik Krishna, Shukla, and the next Krishna.
        let day = try #require(DayPanchang(date))
        #expect(day.lunarMonth == month)
    }

    @Test func adhikMonthNames() {
        #expect(LunarMonth(month: 2, isAdhik: true).name(style: .nepali) == "अधिक जेठ")
        #expect(LunarMonth(month: 2, isAdhik: true).name(style: .transliterated) == "Adhik Jestha")
    }

    @Test func kathmanduSunTimesInMidDecember() throws {
        let day = try #require(DayPanchang(BikramSambatDate(year: 2083, month: 8, day: 29)))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .nepal
        let rise = calendar.dateComponents([.hour, .minute], from: day.sunrise)
        let set = calendar.dateComponents([.hour, .minute], from: day.sunset)
        let riseMinutes = (rise.hour ?? 0) * 60 + (rise.minute ?? 0)
        let setMinutes = (set.hour ?? 0) * 60 + (set.minute ?? 0)
        #expect((6 * 60 + 42 ... 6 * 60 + 52).contains(riseMinutes))
        #expect((17 * 60 + 5 ... 17 * 60 + 15).contains(setMinutes))
        let noon = try #require(GregorianDate(year: 2026, month: 12, day: 15).noonUTC)
        #expect(calendar.isDate(day.sunrise, inSameDayAs: noon))
    }

    @Test func tithisAdvanceWithoutGapsAcrossTwoYears() throws {
        var previous = try #require(DayPanchang(BikramSambatDate(year: 2082, month: 1, day: 1)))
        var date = try #require(GregorianDate(previous.date))
        for _ in 0 ..< 730 {
            date = try #require(date.advanced(byDays: 1))
            let civil = try #require(BikramSambatDate(date))
            let day = try #require(DayPanchang(civil))
            let step = (day.tithi.number - previous.tithi.number + 30) % 30
            // A tithi can span two sunrises (0) or end between them (2).
            #expect((0 ... 2).contains(step), "\(day.date)")
            #expect(day.sunrise < day.sunset)
            #expect(day.tithiEnds > day.sunrise)
            #expect((0 ... 1).contains(day.moonIllumination))
            previous = day
        }
    }

    @Test func datesOutsideTheDatasetHaveNoPanchang() {
        #expect(DayPanchang(BikramSambatDate(year: 2090, month: 1, day: 1)) == nil)
        #expect(DayPanchang(BikramSambatDate(year: 2083, month: 1, day: 40)) == nil)
    }

    @Test func tithiNumbering() throws {
        #expect(Tithi(number: 0) == nil)
        #expect(Tithi(number: 31) == nil)
        #expect(Tithi(paksha: .shukla, day: 16) == nil)
        let aunsi = try #require(Tithi(paksha: .krishna, day: 15))
        #expect(aunsi.number == 30)
        #expect(aunsi.paksha == .krishna)
        #expect(aunsi.day == 15)
        #expect(aunsi.fullName(style: .nepali) == "औंसी")
        #expect(aunsi.fullName(style: .transliterated) == "Aunsi")
        let purnima = try #require(Tithi(number: 15))
        #expect(purnima.fullName(style: .transliterated) == "Purnima")
        let saptami = try #require(Tithi(number: 7))
        #expect(saptami.fullName(style: .nepali) == "शुक्ल सप्तमी")
        let krishnaSaptami = try #require(Tithi(number: 22))
        #expect(krishnaSaptami.fullName(style: .transliterated) == "Krishna Saptami")
    }

    @Test func nakshatraNames() throws {
        #expect(Nakshatra(number: 0) == nil)
        #expect(Nakshatra(number: 28) == nil)
        let first = try #require(Nakshatra(number: 1))
        let last = try #require(Nakshatra(number: 27))
        #expect(first.name(style: .transliterated) == "Ashwini")
        #expect(last.name(style: .nepali) == "रेवती")
        #expect(Paksha.krishna.name(style: .nepali) == "कृष्ण")
    }

    @Test func decodingRefusesNumbersOutsideTheirRange() throws {
        let decoder = JSONDecoder()
        let tithi = try JSONEncoder().encode(try #require(Tithi(number: 22)))
        #expect(try decoder.decode(Tithi.self, from: tithi) == Tithi(number: 22))
        #expect(throws: DecodingError.self) { try decoder.decode(Tithi.self, from: Data(#"{"number":0}"#.utf8)) }
        #expect(throws: DecodingError.self) { try decoder.decode(Tithi.self, from: Data(#"{"number":31}"#.utf8)) }
        #expect(throws: DecodingError.self) { try decoder.decode(Nakshatra.self, from: Data(#"{"number":28}"#.utf8)) }
        #expect(try decoder.decode(Nakshatra.self, from: Data(#"{"number":27}"#.utf8)) == Nakshatra(number: 27))
    }
}
