// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
@testable import NepalKitTools
import Testing

struct AskParserTests {
    @Test(arguments: [
        ("15 Poush 2083", AskQuery.day(AskDate(.bikramSambat, year: 2083, month: 9, day: 15))),
        ("१५ पुस २०८३", .day(AskDate(.bikramSambat, year: 2083, month: 9, day: 15))),
        ("१५ पुष", .day(AskDate(.bikramSambat, year: nil, month: 9, day: 15))),
        ("2083-09-15", .day(AskDate(.bikramSambat, year: 2083, month: 9, day: 15))),
        ("2027-01-15", .day(AskDate(.gregorian, year: 2027, month: 1, day: 15))),
        ("2027-01-15 BS", .day(AskDate(.bikramSambat, year: 2027, month: 1, day: 15))),
        ("1/15/2027", .day(AskDate(.gregorian, year: 2027, month: 1, day: 15))),
        ("Jan 15", .day(AskDate(.gregorian, year: nil, month: 1, day: 15))),
        ("days until 1 Magh", .daysUntil(AskDate(.bikramSambat, year: nil, month: 10, day: 1))),
        ("माघ १ सम्म कति दिन", .daysUntil(AskDate(.bikramSambat, year: nil, month: 10, day: 1))),
    ])
    func datesInEitherCalendarAndScript(_ text: String, _ query: AskQuery) {
        #expect(AskParser.parse(text) == query)
    }

    @Test(arguments: [
        ("tomorrow", 1), ("भोलि", 1), ("day after tomorrow", 2), ("पर्सि", 2), ("hijo", -1),
        ("in 10 days", 10), ("10 days later", 10), ("३ दिन अघि", -3), ("३ दिनपछि", 3), ("2 weeks ago", -14),
    ])
    func daysFromToday(_ text: String, _ days: Int) {
        #expect(AskParser.parse(text) == .relative(days))
    }

    @Test(arguments: ["in 2000000000000000000 weeks", "2000000000000000000 weeks ago", "-9223372036854775808 days ago"])
    func countsTooLargeToAddAreNotRead(_ text: String) {
        #expect(AskParser.parse(text) == nil)
    }

    @Test(arguments: [
        "in 99999999999999999999999 days", "९९९९९९९९९९९९९९९९९९९९९९९ दिन पछि", "in 1000000000000 days", "1000000000000 days ago",
        "99999999999999999-01-01", "9223372036854775807-01-01", "1/1/99999999999999999", "Jan 1 99999999999999999",
    ])
    func hugeNumbersAreAnsweredOrRefused(_ text: String) {
        let tools = CalendarTools(today: GregorianDate(year: 2026, month: 12, day: 16))
        if let query = AskParser.parse(text) { _ = try? tools.answer(query) }
    }

    @Test func tithis() {
        #expect(AskParser.parse("tithi today") == .tithi(nil, offset: 0))
        #expect(AskParser.parse("आजको तिथि") == .tithi(nil, offset: 0))
        #expect(AskParser.parse("tithi tomorrow?") == .tithi(nil, offset: 1))
        #expect(AskParser.parse("tithi on 1 Magh") == .tithi(AskDate(.bikramSambat, year: nil, month: 10, day: 1), offset: 0))
        #expect(AskParser.parse("next purnima") == .nextTithi(day: 15, paksha: .shukla, lunarMonth: nil))
        #expect(AskParser.parse("अर्को औंसी कहिले") == .nextTithi(day: 15, paksha: .krishna, lunarMonth: nil))
        #expect(AskParser.parse("ekadashi") == .nextTithi(day: 11, paksha: nil, lunarMonth: nil))
        #expect(AskParser.parse("Magh Shukla Panchami") == .nextTithi(day: 5, paksha: .shukla, lunarMonth: 10))
        #expect(AskParser.parse("माघ शुक्ल पञ्चमी") == .nextTithi(day: 5, paksha: .shukla, lunarMonth: 10))
    }

    @Test func festivalsByName() {
        #expect(AskParser.parse("When is Dashain?") == .festival("dashain"))
        #expect(AskParser.parse("तिहार कहिले हो") == .festival("तिहार"))
        #expect(AskParser.parse("how many days to Maghe Sankranti") == .festival("maghe sankranti"))
        #expect(AskParser.parse("upcoming festivals") == .upcoming)
        #expect(AskParser.parse("next holiday") == .upcoming)
        #expect(AskParser.parse("  ?  ") == nil)
        #expect(AskParser.parse("when is") == nil)
    }

    @Test func otherNamesForFestivalsAndCommonPhrases() {
        #expect(AskParser.parse("When is the festival of lights?") == .festival("Laxmi Puja"))
        #expect(AskParser.parse("diwali") == .festival("Laxmi Puja"))
        #expect(AskParser.parse("दसैं कहिले") == .festival("Dashain"))
        #expect(AskParser.parse("when is the new year") == .festival("Nepali New Year"))
        #expect(AskParser.parse("Nepal Sambat New Year") == .festival("nepal sambat new"))
        #expect(AskParser.parse("next full moon") == .nextTithi(day: 15, paksha: .shukla, lunarMonth: nil))
        #expect(AskParser.parse("the new moon in Kartik") == .nextTithi(day: 15, paksha: .krishna, lunarMonth: 7))
        #expect(AskParser.parse("a week from today") == .relative(7))
        #expect(AskParser.parse("in a fortnight") == .relative(14))
        #expect(AskParser.parse("3 days from now") == .relative(3))
    }

    @Test func aTithiInAFestivalsNameIsTheFestival() {
        #expect(AskParser.parse("When is Janai Purnima") == .festival("janai purnima"))
        #expect(AskParser.parse("Vijaya Dashami") == .festival("vijaya dashami"))
        #expect(AskParser.parse("दशैंको टीका") == .festival("दशैं टीका"))
    }

    @Test func whatItCantReadItLeavesToTheModel() {
        #expect(AskParser.parse("magh") == nil)
        #expect(AskParser.parse("15") == nil)
        #expect(AskParser.parse("5 days after 1 Magh") == nil)
        #expect(AskParser.parse("10 days before 15 Poush") == nil)
        #expect(AskParser.parse("next purnima 2084") == nil)
        #expect(AskParser.parse("ekadashi tomorrow") == nil)
        #expect(AskParser.parse("tomorrow 15") == nil)
        #expect(AskParser.parse("1 Magh Poush") == nil)
        let tools = CalendarTools(today: GregorianDate(year: 2026, month: 12, day: 16))
        let compound = AskParser.parse("3 days before Dashain")
        #expect(compound == .festival("3 before dashain"))
        #expect(throws: ToolFailure.self) { try compound.map { try tools.answer($0) } }
    }

    @Test func everyFestivalAndHolidayIsFoundByItsName() throws {
        let tools = CalendarTools(today: GregorianDate(year: 2026, month: 4, day: 14))
        let names = FestivalCalendar.panchanga.allEntries.flatMap { $0.festivals.flatMap { [$0.english, $0.nepali] } }
            + PublicHolidayCalendar.gazette.allEntries.flatMap { $0.holidays.flatMap { [$0.english, $0.nepali].compactMap(\.self) } }
        var misread: [String] = []
        for name in Set(names) {
            guard let expected = try? tools.festival(named: name) else { continue }
            guard let query = AskParser.parse("when is \(name)"), let answer = try? tools.answer(query),
                  case let .day(day) = answer, day == expected
            else { misread.append(name); continue }
        }
        #expect(misread.isEmpty, "read wrongly: \(misread.sorted())")
        let lost = Set(AskVocabulary.festivalAliases.values).filter { (try? tools.festival(named: $0)) == nil }
        #expect(lost.isEmpty, "aliases for no festival: \(lost.sorted())")
    }

    @Test func theNamesComeFromCoreInBothScripts() {
        for month in 1 ... 12 {
            for style in MonthNameStyle.allCases {
                #expect(AskVocabulary.bikramSambatMonths[BikramSambatDate.monthName(month, style: style).lowercased()] == month)
            }
        }
        #expect(AskVocabulary.tithis["पूर्णिमा"] == 15 && AskVocabulary.tithis["purnima"] == 15)
    }
}

struct AskAnswerTests {
    private let tools = CalendarTools(today: GregorianDate(year: 2026, month: 12, day: 16))

    @Test func datesAndOffsetsResolveToDays() throws {
        guard case let .day(magh) = try tools.answer(.day(AskDate(.bikramSambat, year: nil, month: 10, day: 1))) else {
            Issue.record("not a day"); return
        }
        #expect(magh.gregorianText.contains("15 January 2027") && magh.daysFromToday == 30)
        guard case let .daysUntil(baisakh) = try tools.answer(.daysUntil(AskDate(.bikramSambat, year: nil, month: 1, day: 1))) else {
            Issue.record("not a span"); return
        }
        #expect(baisakh.bikramSambat.year == 2084)
        guard case let .day(tomorrow) = try tools.answer(.relative(1)) else { Issue.record("not a day"); return }
        #expect(tomorrow.daysFromToday == 1)
    }

    @Test func aFestivalsNameIsMatchedByWholeWords() {
        #expect(CalendarTools.name("Holi (Tarai)", matches: "holi"))
        #expect(!CalendarTools.name("Dashain holiday", matches: "holi"))
        #expect(CalendarTools.name("Ghatasthapana", matches: "ghatas"))
        #expect(CalendarTools.name("कागतिहार", matches: "तिहार"))
        #expect(!CalendarTools.name("Maghe Sankranti", matches: "()"))
        let spring = CalendarTools(today: GregorianDate(year: 2026, month: 4, day: 14))
        #expect((try? spring.festival(named: "Holi"))?.observances.contains { $0.english.hasPrefix("Holi") } == true)
    }

    @Test func theModelsFestivalListIsWhatLiesAhead() {
        let names = tools.festivalNames()
        #expect(names.contains("Maghe Sankranti") && Set(names).count == names.count)
        #expect(!names.contains("Bhai Tika"))
        #expect(CalendarTools(today: GregorianDate(year: 2030, month: 1, day: 1)).festivalNames().isEmpty)
    }

    @Test func tithisAndFestivals() throws {
        guard case let .tithi(today) = try tools.answer(.tithi(nil, offset: 0)) else { Issue.record("not a tithi"); return }
        #expect(today.day.daysFromToday == 0)
        guard case let .nextTithi(tithi, _, day) = try tools.answer(.nextTithi(day: 11, paksha: nil, lunarMonth: nil)) else {
            Issue.record("not a tithi date"); return
        }
        #expect(tithi.day == 11 && (0 ... 16).contains(day.daysFromToday ?? -1))
        guard case let .day(maghe) = try tools.answer(.festival("maghe")) else { Issue.record("not a festival"); return }
        #expect(maghe.daysFromToday == 30)
        guard case let .upcoming(days) = try tools.answer(.upcoming) else { Issue.record("not a list"); return }
        #expect(!days.isEmpty)
        #expect(throws: ToolFailure.self) { try tools.answer(.festival("nothing at all")) }
    }
}
