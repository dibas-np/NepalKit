// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
@testable import NepalKitStore
import Testing

struct CloudSyncTests {
    @Test func onlyASignedBuildSyncs() {
        #expect(CloudSync.isEnabled("YES"))
        #expect(CloudSync.isEnabled(true))
        #expect(!CloudSync.isEnabled("NO"))
        #expect(!CloudSync.isEnabled("$(CODE_SIGNING_ALLOWED)"))
        #expect(!CloudSync.isEnabled(false))
        #expect(!CloudSync.isEnabled(nil))
    }

    @Test func aBundleWithoutTheKeyStaysLocal() {
        #expect(!CloudSync.isEnabled(in: Bundle(for: Marker.self)))
    }

    @Test func theStoreNamesNepalKitsContainer() {
        #expect(String(describing: CloudSync.database(syncs: true)).contains(CloudSync.containerIdentifier))
        #expect(!String(describing: CloudSync.database(syncs: false)).contains(CloudSync.containerIdentifier))
    }
}

private final class Marker {}
