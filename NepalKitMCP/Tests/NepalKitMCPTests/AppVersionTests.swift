// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKitMCP

struct AppVersionTests {
    private func makeApp(version: String) throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let contents = root.appending(path: "NepalKit.app/Contents")
        try FileManager.default.createDirectory(at: contents.appending(path: "Helpers"), withIntermediateDirectories: true)
        let info: NSDictionary = ["CFBundleShortVersionString": version]
        try info.write(to: contents.appending(path: "Info.plist"))
        return contents.appending(path: "Helpers/nepalkit-mcp")
    }

    @Test func aHelperInsideAnAppReportsTheAppsVersion() throws {
        #expect(AppVersion.resolve(executableURL: try makeApp(version: "9.8.7")) == "9.8.7")
    }

    @Test func anExecutableOutsideAnAppReportsDev() {
        #expect(AppVersion.resolve(executableURL: URL(filePath: "/usr/local/bin/nepalkit-mcp")) == "dev")
        #expect(AppVersion.resolve(executableURL: nil) == "dev")
    }
}
