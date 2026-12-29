// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

extension Path {
    /// Reads the commands NepalKit's art uses: M, L, H, V, C, Q and Z, and their
    /// lowercase forms, measured from the current point.
    init(svg: String) {
        self.init()
        let scanner = Scanner(string: svg)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: " ,\n")
        let commands = CharacterSet(charactersIn: "MLHVCQZmlhvcqz")
        while let command = scanner.scanCharacter(), String(command).rangeOfCharacter(from: commands) != nil {
            let origin = command.isLowercase ? currentPoint ?? .zero : .zero
            let number = { scanner.scanDouble() ?? 0 }
            let point = { let x = number(); return CGPoint(x: origin.x + x, y: origin.y + number()) }
            let here = currentPoint ?? .zero
            switch command.uppercased() {
            case "M": move(to: point())
            case "L": addLine(to: point())
            case "H": addLine(to: CGPoint(x: origin.x + number(), y: here.y))
            case "V": addLine(to: CGPoint(x: here.x, y: origin.y + number()))
            case "C":
                let first = point(), second = point()
                addCurve(to: point(), control1: first, control2: second)
            case "Q":
                let control = point()
                addQuadCurve(to: point(), control: control)
            default: closeSubpath()
            }
        }
    }
}
