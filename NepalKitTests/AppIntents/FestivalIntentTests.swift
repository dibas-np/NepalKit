// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct FestivalIntentTests {
    private let december16 = GregorianDate(year: 2026, month: 12, day: 16)

    @Test func festivalsAheadAreListedOnceEach() {
        let festivals = FestivalEntity.upcoming(from: december16)
        #expect(festivals.contains { $0.id == "Maghe Sankranti" && $0.nepali == "माघसङ्क्रान्ति" })
        #expect(Set(festivals.map(\.id)).count == festivals.count)
        #expect(FestivalEntity.upcoming(from: nil).isEmpty)
    }

    @Test func theQueryFindsFestivalsByNameInEitherScript() async throws {
        let query = FestivalEntityQuery()
        #expect(try await query.entities(matching: "maghe").map(\.id).contains("Maghe Sankranti"))
        #expect(try await query.entities(for: ["Maghe Sankranti", "Nothing"]).map(\.id).allSatisfy { $0 == "Maghe Sankranti" })
        #expect(!(try await query.suggestedEntities()).isEmpty)
    }

    @Test func siriSaysWhenAFestivalIs() throws {
        let countdown = try WhenIsFestivalIntent.countdown(to: "Maghe Sankranti", now: try TestDates.utc(2026, 12, 16, 6, 0), timeZone: .nepal)
        #expect(countdown.daysAway == 30)
        let dialog = WhenIsFestivalIntent.dialog("Maghe Sankranti", countdown)
        #expect(dialog.hasPrefix("Maghe Sankranti is in 30 days, on Friday, 1 Magh 2083"))
        #expect(dialog.contains("15 January 2027"))
        #expect(throws: SiriIntentError.self) {
            try WhenIsFestivalIntent.countdown(to: "Nothing", now: .now, timeZone: .nepal)
        }
    }

    @Test func followingByNameNeedsAFestivalAhead() throws {
        let model = FestivalsModel(now: try TestDates.utc(2026, 12, 16, 6, 0))
        #expect(model.follow(named: "Maghe Sankranti"))
        #expect(model.followed == ["Maghe Sankranti"])
        #expect(!model.follow(named: "Nothing"))
    }

    @Test func theIntentsAnswerForAFestivalAhead() async throws {
        // Whatever is next in the data, so the test keeps working as the year goes by.
        guard let next = FestivalEntity.upcoming().first else { return }
        var when = WhenIsFestivalIntent()
        when.festival = next
        _ = try await when.perform()

        let model = FestivalsModel()
        FollowFestivalIntent.festivals = model
        defer { FollowFestivalIntent.festivals = nil }
        var follow = FollowFestivalIntent()
        follow.festival = next
        _ = try await follow.perform()
        #expect(model.followed.contains(next.id))

        follow.festival = FestivalEntity(id: "Nothing", nepali: "")
        await #expect(throws: SiriIntentError.self) { _ = try await follow.perform() }
    }

    @Test func theIntentsDescribeThemselves() {
        // Shortcuts reads these when listing the actions.
        _ = WhenIsFestivalIntent.parameterSummary
        _ = FollowFestivalIntent.parameterSummary
        #expect(!WhenIsFestivalIntent.description.descriptionText.key.isEmpty)
        #expect(!FollowFestivalIntent.description.descriptionText.key.isEmpty)
        let shown = FestivalEntity(id: "Maghe Sankranti", nepali: "माघसङ्क्रान्ति").displayRepresentation
        #expect(String(localized: shown.title) == "Maghe Sankranti")
    }
}
