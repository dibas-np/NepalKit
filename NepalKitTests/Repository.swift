// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

enum Repository {
    /// The checkout root, found by walking up from this file to `NepalKit.xcodeproj`.
    nonisolated static var root: URL {
        var directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        while directory.path != "/" {
            if FileManager.default.fileExists(atPath: directory.appending(path: "NepalKit.xcodeproj").path) {
                return directory
            }
            directory.deleteLastPathComponent()
        }
        return directory
    }

    nonisolated static func file(_ relativePath: String) -> URL {
        root.appending(path: relativePath)
    }

    /// Every Swift file under `NepalKit/`, keyed by its path relative to that folder.
    nonisolated static func appSources() throws -> [String: String] {
        let directory = file("NepalKit").standardizedFileURL
        guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else {
            throw CocoaError(.fileReadUnknown)
        }
        let prefix = directory.path + "/"
        return try enumerator
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" && !$0.pathComponents.contains("Assets.xcassets") }
            .reduce(into: [String: String]()) { sources, url in
                let path = String(url.standardizedFileURL.path.dropFirst(prefix.count))
                sources[path] = try String(contentsOf: url, encoding: .utf8)
            }
    }
}
