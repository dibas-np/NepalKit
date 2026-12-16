// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
@testable import NepalKitTools
import Testing

struct PaperDatesTests {
    @Test func anInvitationsDateTakesTheHeadingAbove() {
        let found = PaperDates.find(in: ["शुभ विवाह", "२०८३ साल माघ १५ गते शनिबार", "बेलुका ६ बजे"])
        #expect(found.map(\.title) == ["शुभ विवाह"])
        #expect(found.map(\.date) == [AskDate(.bikramSambat, year: 2083, month: 10, day: 15)])
    }

    @Test func aDateWithItsOwnWordsKeepsThem() {
        let found = PaperDates.find(in: [
            "Wedding Reception", "Saturday, 15 Magh 2083", "Mehendi: 13 Magh 2083", "Bratabandha on 2083-11-02", "6 PM onwards",
        ])
        #expect(found.map(\.title) == ["Wedding Reception", "Mehendi", "Bratabandha"])
        #expect(found.map(\.date) == [
            AskDate(.bikramSambat, year: 2083, month: 10, day: 15), AskDate(.bikramSambat, year: 2083, month: 10, day: 13),
            AskDate(.bikramSambat, year: 2083, month: 11, day: 2),
        ])
    }

    @Test func theDayIsTheNumberBesideTheMonth() {
        #expect(PaperDates.find(in: ["6 PM, 15 Magh 2083"]).map(\.date) == [AskDate(.bikramSambat, year: 2083, month: 10, day: 15)])
        #expect(PaperDates.find(in: ["You may bring 2 guests"]).isEmpty)
        #expect(PaperDates.find(in: ["Saturday the 15th of January"]).isEmpty)
        #expect(PaperDates.find(in: ["the 15 of January 2027"]).map(\.date) == [AskDate(.gregorian, year: 2027, month: 1, day: 15)])
        #expect(PaperDates.find(in: ["शुभ विवाह", "२०८३ साल माघ १५ गते"]).first?.line == "२०८३ साल माघ १५ गते")
    }

    @Test func aPageWithoutDatesFindsNone() {
        #expect(PaperDates.find(in: ["", "Dear friends", "Please join us"]).isEmpty)
        #expect(PaperDates.find(in: ["15 Magh 2083", "15 Magh 2083"]).count == 1)
    }
}
