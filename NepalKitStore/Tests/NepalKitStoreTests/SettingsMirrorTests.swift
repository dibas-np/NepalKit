// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKitStore

struct SettingsMirrorTests {
    final class FakeCloud: SettingsCloud {
        var values: [String: Any] = [:]
        var syncs = 0

        func object(forKey key: String) -> Any? { values[key] }
        func set(_ value: Any?, forKey key: String) { values[key] = value }
        func synchronize() -> Bool {
            syncs += 1
            return true
        }
    }

    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "settings-mirror-\(UUID().uuidString)"))
    }

    @Test func pushSendsOnlyWhatChanged() throws {
        let local = try defaults()
        let cloud = FakeCloud()
        let mirror = SettingsMirror(local: local, cloud: cloud)
        local.set("devanagari", forKey: SharedSettings.digitScriptKey)
        local.set("left", forKey: "menuBarLabelStyle")
        mirror.push()
        #expect(cloud.values[SharedSettings.digitScriptKey] as? String == "devanagari")
        #expect(cloud.values["menuBarLabelStyle"] == nil, "one machine's menu bar stays local")
        #expect(cloud.syncs == 1)
        mirror.push()
        #expect(cloud.syncs == 1, "nothing new, nothing sent")
    }

    @Test func pullTakesSyncedKeysAndSaysWhetherAnythingChanged() throws {
        let local = try defaults()
        let cloud = FakeCloud()
        let mirror = SettingsMirror(local: local, cloud: cloud)
        cloud.values[SharedSettings.followedFestivalsKey] = ["Maghe Sankranti"]
        cloud.values["hiddenCalendarIDs"] = ["work"]
        #expect(mirror.pull())
        #expect(local.stringArray(forKey: SharedSettings.followedFestivalsKey) == ["Maghe Sankranti"])
        #expect(local.object(forKey: "hiddenCalendarIDs") == nil)
        #expect(!mirror.pull(), "already up to date")
        cloud.values[SharedSettings.remindsHolidaysKey] = false
        #expect(!mirror.pull([SharedSettings.digitScriptKey]), "only the named keys")
        #expect(mirror.pull([SharedSettings.remindsHolidaysKey, "hiddenCalendarIDs"]))
        #expect(local.object(forKey: SharedSettings.remindsHolidaysKey) as? Bool == false)
    }

    @Test func pushNeverDeletesOrRevertsWhatItDidNotChange() throws {
        let local = try defaults()
        let cloud = FakeCloud()
        let mirror = SettingsMirror(local: local, cloud: cloud)
        // Another device saved a value this one never set: pushing leaves it.
        cloud.values[SharedSettings.monthNameStyleKey] = "nepali"
        mirror.push()
        #expect(cloud.values[SharedSettings.monthNameStyleKey] as? String == "nepali")

        // Both in step, then iCloud changes before this device pulls: pushing
        // on an unrelated save doesn't put the old value back.
        local.set("latin", forKey: SharedSettings.digitScriptKey)
        mirror.push()
        cloud.values[SharedSettings.digitScriptKey] = "devanagari"
        local.set("x", forKey: "unrelated")
        mirror.push()
        #expect(cloud.values[SharedSettings.digitScriptKey] as? String == "devanagari")
        #expect(mirror.pull())
        #expect(local.string(forKey: SharedSettings.digitScriptKey) == "devanagari")

        // A change made here after that is sent.
        local.set("latin", forKey: SharedSettings.digitScriptKey)
        mirror.push()
        #expect(cloud.values[SharedSettings.digitScriptKey] as? String == "latin")
    }

    @Test func syncIsOffUntilTheAppSaysSo() {
        #expect(!SettingsMirror.isEnabled(in: Bundle(for: FakeCloud.self)))
    }
}
