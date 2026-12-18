// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKitStore

struct SettingsMirrorTests {
    final class FakeCloud: SettingsCloud {
        var values: [String: Any] = [:]
        var syncs = 0

        var dictionaryRepresentation: [String: Any] { values }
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

    @Test func aChangeMadeWhileNotSyncingIsSentNotUndone() throws {
        let local = try defaults()
        let cloud = FakeCloud()
        let mirror = SettingsMirror(local: local, cloud: cloud)
        local.set("latin", forKey: SharedSettings.digitScriptKey)
        mirror.push()

        local.set("devanagari", forKey: SharedSettings.digitScriptKey)
        #expect(!mirror.pull())
        #expect(local.string(forKey: SharedSettings.digitScriptKey) == "devanagari")
        mirror.push()
        #expect(cloud.values[SharedSettings.digitScriptKey] as? String == "devanagari")

        cloud.values[SharedSettings.digitScriptKey] = "latin"
        #expect(mirror.pull(), "with nothing pending here, another device's change still arrives")
        #expect(local.string(forKey: SharedSettings.digitScriptKey) == "latin")
    }

    @Test func aNewDeviceTakesWhatIsAlreadyInICloud() throws {
        let local = try defaults()
        let cloud = FakeCloud()
        cloud.values[SharedSettings.monthNameStyleKey] = "nepali"
        local.set("transliterated", forKey: SharedSettings.monthNameStyleKey)

        #expect(SettingsMirror(local: local, cloud: cloud).pull())
        #expect(local.string(forKey: SharedSettings.monthNameStyleKey) == "nepali")
    }

    @Test func followsOnTwoMacsAtOnceAreBothKept() throws {
        let cloud = FakeCloud()
        let home = try defaults(), work = try defaults()
        let homeMirror = SettingsMirror(local: home, cloud: cloud), workMirror = SettingsMirror(local: work, cloud: cloud)
        home.set(["Dashain"], forKey: SharedSettings.followedFestivalsKey)
        work.set(["Tihar"], forKey: SharedSettings.followedFestivalsKey)

        homeMirror.push()
        workMirror.push()
        #expect(homeMirror.pull())
        #expect(workMirror.pull())

        #expect(Set(home.stringArray(forKey: SharedSettings.followedFestivalsKey) ?? []) == ["Dashain", "Tihar"])
        #expect(Set(work.stringArray(forKey: SharedSettings.followedFestivalsKey) ?? []) == ["Dashain", "Tihar"])
    }

    @Test func anUnfollowElsewhereRemovesItHereButKeepsWhatThisMacAdded() throws {
        let cloud = FakeCloud()
        let home = try defaults(), work = try defaults()
        let homeMirror = SettingsMirror(local: home, cloud: cloud), workMirror = SettingsMirror(local: work, cloud: cloud)
        home.set(["Dashain", "Tihar"], forKey: SharedSettings.followedFestivalsKey)
        homeMirror.push()
        workMirror.pull()

        work.set(["Tihar"], forKey: SharedSettings.followedFestivalsKey)
        workMirror.push()
        home.set(["Dashain", "Tihar", "Holi"], forKey: SharedSettings.followedFestivalsKey)
        #expect(homeMirror.pull())

        #expect(home.stringArray(forKey: SharedSettings.followedFestivalsKey) == ["Tihar", "Holi"])
        homeMirror.push()
        #expect(cloud.values[SettingsMirror.followPrefix + "Holi"] as? Bool == true)
        #expect(cloud.values[SettingsMirror.followPrefix + "Dashain"] == nil)
    }

    @Test func theEarlierSingleListIsReadAsFollowsToAdd() throws {
        let cloud = FakeCloud()
        let local = try defaults()
        let mirror = SettingsMirror(local: local, cloud: cloud)
        cloud.values[SharedSettings.followedFestivalsKey] = ["Holi"]
        local.set(["Tihar"], forKey: SharedSettings.followedFestivalsKey)

        #expect(mirror.pull())
        mirror.push()

        #expect(local.stringArray(forKey: SharedSettings.followedFestivalsKey) == ["Tihar", "Holi"])
        #expect(cloud.values[SettingsMirror.followPrefix + "Tihar"] as? Bool == true)
        #expect(cloud.values[SettingsMirror.followPrefix + "Holi"] as? Bool == true)
    }

    @Test func pushNeverDeletesOrRevertsWhatItDidNotChange() throws {
        let local = try defaults()
        let cloud = FakeCloud()
        let mirror = SettingsMirror(local: local, cloud: cloud)
        cloud.values[SharedSettings.monthNameStyleKey] = "nepali"
        mirror.push()
        #expect(cloud.values[SharedSettings.monthNameStyleKey] as? String == "nepali")

        local.set("latin", forKey: SharedSettings.digitScriptKey)
        mirror.push()
        cloud.values[SharedSettings.digitScriptKey] = "devanagari"
        local.set("x", forKey: "unrelated")
        mirror.push()
        #expect(cloud.values[SharedSettings.digitScriptKey] as? String == "devanagari")
        #expect(mirror.pull())
        #expect(local.string(forKey: SharedSettings.digitScriptKey) == "devanagari")

        local.set("latin", forKey: SharedSettings.digitScriptKey)
        mirror.push()
        #expect(cloud.values[SharedSettings.digitScriptKey] as? String == "latin")
    }
}
