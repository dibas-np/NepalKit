// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// The App Group the app shares with its widgets and, on the Watch, its
/// complications: one store and one set of shared settings.
public enum AppGroup {
    /// A Mac group prefixed with the team ID needs no provisioning profile.
    /// The Watch can't use that form, so it has a registered `group.` one.
    public static let identifier = BuildIdentifier.value("NepalKitAppGroup", otherwise: release)

    private static var release: String {
        #if os(watchOS)
        "group.com.dibas.NepalKit"
        #else
        "CA89X9954L.com.dibas.NepalKit"
        #endif
    }

    /// Settings the widgets and complications read, such as the digit script.
    public static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    /// The shared container, or nil when the build isn't entitled to the group.
    public static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }
}
