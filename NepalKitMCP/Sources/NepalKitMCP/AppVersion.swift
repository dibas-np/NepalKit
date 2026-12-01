// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// The version of the NepalKit.app the server ships in, so the version lives
/// only in the app's Info.plist.
enum AppVersion {
    static let outsideApp = "dev"

    /// Reads `CFBundleShortVersionString` from the app that holds
    /// `Contents/Helpers/<executable>`, or returns `outsideApp`.
    static func resolve(executableURL: URL?) -> String {
        guard let executable = executableURL?.resolvingSymlinksInPath() else {
            return outsideApp
        }
        let helpers = executable.deletingLastPathComponent()
        let contents = helpers.deletingLastPathComponent()
        let app = contents.deletingLastPathComponent()
        guard helpers.lastPathComponent == "Helpers",
              contents.lastPathComponent == "Contents",
              app.pathExtension == "app",
              let info = NSDictionary(contentsOf: contents.appending(path: "Info.plist")),
              let version = info["CFBundleShortVersionString"] as? String
        else {
            return outsideApp
        }
        return version
    }
}
