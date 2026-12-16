// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import SwiftUI

/// NepalKit uses the system's colours, so they follow Dark Mode, Increase Contrast
/// and the accent colour the user picks.
extension ShapeStyle where Self == Color {
    /// Today's marker and its date, as text or a line.
    static var today: Color { .readableRed }

    /// Saturdays and public holidays.
    static var holiday: Color { .readableRed }

    /// The red behind white text: the date card and today's marker.
    static var todayFill: Color { .againstWhite(.red) }

    /// The system red as text, adjusted only as far as 4.5:1 needs: darkened for
    /// white in Light Mode, lightened for dark glass in Dark Mode.
    private static var readableRed: Color {
        let light = NSColor(Color.againstWhite(.red))
        let dark = NSColor(Color.againstDarkGlass(.red))
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }

    /// A system colour, darkened only as far as it needs to contrast 4.5:1 with
    /// white (aiming at 4.8:1), the same in either appearance: for a fill behind
    /// white text, or text on white. White on the system red is about 3.4:1.
    static func againstWhite(_ color: Color) -> Color {
        var light = EnvironmentValues()
        light.colorScheme = .light
        let resolved = color.resolve(in: light)
        let scale = min(1, 0.17 / resolved.luminance)
        return Color(Color.Resolved(
            colorSpace: .sRGBLinear,
            red: resolved.linearRed * scale,
            green: resolved.linearGreen * scale,
            blue: resolved.linearBlue * scale
        ))
    }

    /// A system colour as Dark Mode draws it, lightened only as far as it needs to
    /// contrast 4.5:1 with dark glass (#363636, aiming at 4.8:1).
    static func againstDarkGlass(_ color: Color) -> Color {
        var dark = EnvironmentValues()
        dark.colorScheme = .dark
        let resolved = color.resolve(in: dark)
        let toWhite = max(0, (0.37 - resolved.luminance) / (1 - resolved.luminance))
        return Color(Color.Resolved(
            colorSpace: .sRGBLinear,
            red: resolved.linearRed + toWhite * (1 - resolved.linearRed),
            green: resolved.linearGreen + toWhite * (1 - resolved.linearGreen),
            blue: resolved.linearBlue + toWhite * (1 - resolved.linearBlue)
        ))
    }
}

extension Color.Resolved {
    /// Relative luminance, as WCAG measures contrast.
    var luminance: Float {
        0.2126 * linearRed + 0.7152 * linearGreen + 0.0722 * linearBlue
    }
}
