// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKit

/// How an Apple Calendar event's repeat, alerts and replies read, as Calendar says them.
struct EventWordingTests {
    @Test func repeatsReadAsCalendarSaysThem() {
        #expect(Strings.repeats(EventRecurrence(frequency: .daily)) == "Repeats daily")
        #expect(Strings.repeats(EventRecurrence(frequency: .daily, interval: 3)) == "Repeats every 3 days")
        #expect(Strings.repeats(EventRecurrence(frequency: .weekly)) == "Repeats weekly")
        #expect(Strings.repeats(EventRecurrence(frequency: .weekly, interval: 2)) == "Repeats every 2 weeks")
        #expect(Strings.repeats(EventRecurrence(frequency: .monthly)) == "Repeats monthly")
        #expect(Strings.repeats(EventRecurrence(frequency: .monthly, interval: 6)) == "Repeats every 6 months")
        #expect(Strings.repeats(EventRecurrence(frequency: .yearly)) == "Repeats yearly")
        #expect(Strings.repeats(EventRecurrence(frequency: .yearly, interval: 4)) == "Repeats every 4 years")
    }

    @Test func alertsSayHowLongBefore() {
        #expect(Strings.alertBefore(0) == "Alert at start")
        #expect(Strings.alertBefore(600) == "Alert 10 minutes before start")
        #expect(Strings.alertBefore(86_400).contains("1 day"))
    }

    @Test func repliesHaveWords() {
        #expect(Strings.response(.accepted) == "Accepted")
        #expect(Strings.response(.declined) == "Declined")
        #expect(Strings.response(.tentative) == "Maybe")
        #expect(Strings.response(.pending) == "Hasn't replied")
    }
}
