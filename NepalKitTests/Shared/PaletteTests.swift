// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI
import Testing
@testable import NepalKit

@MainActor
struct PaletteTests {
    @Test(arguments: [Color.red, .orange, .indigo])
    func whiteTextReadsOnFillsInEitherAppearance(_ color: Color) {
        for scheme in [ColorScheme.light, .dark] {
            #expect(Self.contrastWithWhite(.againstWhite(color), scheme) >= 4.5, "\(color) in \(scheme)")
        }
    }

    @Test func fillsDarkenOnlyAsFarAsWhiteNeeds() {
        #expect(Self.contrastWithWhite(.red, .dark) < 4.5)
        #expect(Self.contrastWithWhite(.todayFill, .dark) < 5)
        #expect(Self.contrastWithWhite(.againstWhite(.indigo), .light) == Self.contrastWithWhite(.indigo, .light))
    }

    @Test func holidayRedReadsOnEitherBackground() {
        #expect(Self.contrastWithWhite(.holiday, .light) >= 4.5)
        #expect(Self.contrast(.red, .dark, against: 0.0368) < 4.5)
        #expect(Self.contrast(.holiday, .dark, against: 0.0368) >= 4.5)
        #expect(Self.contrast(.today, .dark, against: 0.0368) >= 4.5)
    }

    @Test(arguments: [(ColorScheme.light, 0.94), (.dark, 0.21)])
    func holidayNumbersReadOnTheirFill(_ scheme: ColorScheme, backgroundGray: Double) {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let fill = Color.holidayFill.resolve(in: environment)
        let over = { (channel: Float) in Double(channel * fill.opacity) + backgroundGray * Double(1 - fill.opacity) }
        let background = Color(red: over(fill.red), green: over(fill.green), blue: over(fill.blue)).resolve(in: environment)
        #expect(Self.contrast(.onHolidayFill, scheme, against: background.luminance) >= 4.5)
    }

    @Test func chipsDarkenTheirTintOnlyInDarkMode() {
        #expect(ObservanceKind.festival.tint(for: .light) == .orange)
        #expect(Self.contrastWithWhite(ObservanceKind.festival.tint(for: .dark), .dark) >= 4.5)
    }

    private static func contrastWithWhite(_ color: Color, _ scheme: ColorScheme) -> Float {
        contrast(color, scheme, against: 1)
    }

    private static func contrast(_ color: Color, _ scheme: ColorScheme, against background: Float) -> Float {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let luminance = color.resolve(in: environment).luminance
        return (max(luminance, background) + 0.05) / (min(luminance, background) + 0.05)
    }
}
