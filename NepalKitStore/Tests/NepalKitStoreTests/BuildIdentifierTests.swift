// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
@testable import NepalKitStore
import Testing

struct BuildIdentifierTests {
    @Test func aBuildNamesItsOwnIdentifier() {
        #expect(BuildIdentifier.resolve("group.com.example.NepalKit", otherwise: "group.com.dibas.NepalKit") == "group.com.example.NepalKit")
    }

    @Test(arguments: [nil, "", "$(NEPALKIT_WATCH_APP_GROUP)", 7] as [(any Sendable)?])
    func aMissingOrUnexpandedValueFallsBackToTheRelease(value: (any Sendable)?) {
        #expect(BuildIdentifier.resolve(value, otherwise: "group.com.dibas.NepalKit") == "group.com.dibas.NepalKit")
    }
}
