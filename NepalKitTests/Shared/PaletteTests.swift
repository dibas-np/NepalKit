// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing

struct PaletteTests {
    /// `Color("Name")` finds nothing and draws clear when the asset is missing.
    @Test func everyNamedColorHasItsAsset() throws {
        let source = try String(contentsOf: Repository.file("NepalKit/Shared/Palette.swift"), encoding: .utf8)
        let names = source.matches(of: /Color\("(\w+)"\)/).map { String($0.output.1) }
        // Crimson is one value in both appearances; Holiday lightens for 4.5:1 on dark glass.
        let expected = ["Crimson": [String](), "Holiday": ["dark"]]
        #expect(names.sorted() == expected.keys.sorted())

        for name in names {
            let url = Repository.file("NepalKit/Assets.xcassets/\(name).colorset/Contents.json")
            let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
            let colors = try #require(json?["colors"] as? [[String: Any]])
            let appearances = colors.compactMap { ($0["appearances"] as? [[String: String]])?.first?["value"] }
            #expect(appearances == expected[name], "\(name) has variants \(appearances)")
        }
    }
}
