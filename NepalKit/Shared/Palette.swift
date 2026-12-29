// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import SwiftUI

extension ShapeStyle where Self == Color {
    static var today: Color { .readableRed() }

    static var holiday: Color { .readableRed() }

    static var holidayFill: Color { .red.opacity(0.18) }

    static var onHolidayFill: Color { .readableRed(light: 0.11, dark: 0.47) }

    static var todayFill: Color { .againstWhite(.red) }

    private static func readableRed(light: Float = 0.17, dark: Float = 0.37) -> Color {
        let light = NSColor(Color.againstWhite(.red, luminance: light))
        let dark = NSColor(Color.againstDarkGlass(.red, luminance: dark))
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }

    static func againstWhite(_ color: Color, luminance: Float = 0.17) -> Color {
        var light = EnvironmentValues()
        light.colorScheme = .light
        let resolved = color.resolve(in: light)
        let scale = min(1, luminance / resolved.luminance)
        return Color(Color.Resolved(
            colorSpace: .sRGBLinear,
            red: resolved.linearRed * scale,
            green: resolved.linearGreen * scale,
            blue: resolved.linearBlue * scale
        ))
    }

    static func againstDarkGlass(_ color: Color, luminance: Float = 0.37) -> Color {
        var dark = EnvironmentValues()
        dark.colorScheme = .dark
        let resolved = color.resolve(in: dark)
        let toWhite = max(0, (luminance - resolved.luminance) / (1 - resolved.luminance))
        return Color(Color.Resolved(
            colorSpace: .sRGBLinear,
            red: resolved.linearRed + toWhite * (1 - resolved.linearRed),
            green: resolved.linearGreen + toWhite * (1 - resolved.linearGreen),
            blue: resolved.linearBlue + toWhite * (1 - resolved.linearBlue)
        ))
    }
}

extension Color.Resolved {
    var luminance: Float {
        0.2126 * linearRed + 0.7152 * linearGreen + 0.0722 * linearBlue
    }
}
