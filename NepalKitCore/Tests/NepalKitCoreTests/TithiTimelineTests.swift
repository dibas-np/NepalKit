// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
@testable import NepalKitCore
import Testing

struct TithiTimelineTests {
    @Test func eachLunationIsWorkedOutOnceForEveryTithi() throws {
        let timeline = TithiTimeline()
        let start = 2461391.0
        for number in 1 ... 30 {
            let tithi = try #require(Tithi(number: number))
            var after = start
            for _ in 0 ..< 3 {
                let entry = try #require(timeline.next(tithi, after: after))
                after = entry.ends
            }
        }
        #expect(timeline.lunationCount <= 6)
    }

    @Test func aTithiIsFoundInTheNextLunationWhenThisOnesHasPassed() throws {
        let purnima = try #require(Tithi(number: 15))
        let first = try #require(TithiTimeline.shared.next(purnima, after: 2461000))
        let second = try #require(TithiTimeline.shared.next(purnima, after: first.ends))
        #expect(second.starts > first.ends)
        #expect((28 ... 31).contains(second.starts - first.starts))
    }
}
