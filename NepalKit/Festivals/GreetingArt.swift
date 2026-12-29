// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// The picture on a greeting card: flat shapes on a 400 by 300 board, which fills
/// the space it gets from the bottom up.
struct GreetingArt: View {
    let occasion: GreetingOccasion
    let date: BikramSambatDate

    private static let board = CGSize(width: 400, height: 300)

    var body: some View {
        Canvas { context, size in
            let scale = max(size.width / Self.board.width, size.height / Self.board.height)
            context.translateBy(x: (size.width - Self.board.width * scale) / 2, y: size.height - Self.board.height * scale)
            context.scaleBy(x: scale, y: scale)
            draw(in: context)
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext) {
        switch occasion {
        case .sankranti: sunrise(context)
        case .dashain: kites(context)
        case .tihar: lamps(context)
        case .lhosar: flags(context)
        case .newYear: number(date.year, on: 0x6155F5, context)
        case .other: number(date.day, on: 0xE5383B, context)
        }
    }

    private func sunrise(_ context: GraphicsContext) {
        background(0xFFCC00, context)
        dot(200, 205, 78, 0xFF8D28, context)
        context.stroke(circle(200, 205, 104), with: .color(Color(hex: 0xFF8D28).opacity(0.35)), lineWidth: 10)
        fill("M0 230 C70 196 130 196 200 222 C270 248 330 230 400 206 V300 H0Z", 0xE8761D, context)
        fill("M0 262 C90 236 170 246 240 262 C300 276 350 270 400 252 V300 H0Z", 0xC85F12, context)
        for (x, y) in [(62, 70), (88, 52), (118, 78), (300, 60), (330, 88), (352, 54)] { dot(Double(x), Double(y), 4.5, 0xFFF4D6, context) }
    }

    private func kites(_ context: GraphicsContext) {
        background(0x0088FF, context)
        for (x, y, scale, color) in [(110.0, 92.0, 1.0, 0xFF383C), (262, 64, 0.82, 0xFFCC00), (322, 150, 0.66, 0xFFFFFF), (176, 170, 0.6, 0x34C759)] {
            var kite = context
            kite.translateBy(x: x, y: y)
            kite.scaleBy(x: scale, y: scale)
            fill("M0 -38 L28 0 L0 38 L-28 0Z", color, kite)
            kite.stroke(Path(svg: "M0 -38 V38 M-28 0 H28"), with: .color(.black.opacity(0.18)), lineWidth: 2)
            kite.stroke(Path(svg: "M0 38 C12 70 -14 92 6 128"), with: .color(.white.opacity(0.8)), lineWidth: 2)
        }
        fill("M0 250 C80 226 150 236 220 252 C290 268 350 250 400 236 V300 H0Z", 0x34C759, context)
        fill("M0 274 C100 258 200 266 280 278 C330 286 370 282 400 272 V300 H0Z", 0x248A3D, context)
    }

    private func lamps(_ context: GraphicsContext) {
        background(0x1E1B4B, context)
        context.stroke(Path(svg: "M-10 40 Q200 150 410 40"), with: .color(Color(hex: 0xFF8D28).opacity(0.5)), lineWidth: 2)
        for index in 0 ... 14 {
            let point = sag(Double(index) / 14, from: 40, control: 150)
            dot(point.x, point.y, 9, index.isMultiple(of: 2) ? 0xFFCC00 : 0xFF8D28, context)
        }
        for x in stride(from: 70.0, through: 330, by: 65) {
            context.fill(circle(x, 214, 34), with: .color(Color(hex: 0xFFCC00).opacity(0.14)))
            fill("M\(x) 214 c4 -10 10 -16 0 -34 c-10 18 -4 24 0 34z", 0xFFCC00, context)
            fill("M\(x - 28) 222 h56 c-4 22 -48 22 -56 0z", 0xFF8D28, context)
        }
        fill("M0 252 H400 V300 H0Z", 0x141236, context)
    }

    private func flags(_ context: GraphicsContext) {
        background(0x00C0E8, context)
        fill("M0 300 L120 120 L170 170 L240 70 L400 300Z", 0xFFFFFF, context)
        fill("M120 120 L150 165 L135 160 L110 190 L95 160Z M240 70 L280 128 L258 120 L232 150 L215 112Z", 0xDFF6FB, context)
        fill("M0 300 L60 220 L110 260 L170 200 L260 280 L330 210 L400 260 V300Z", 0x6155F5, context)
        let colors = [0x0088FF, 0xFFFFFF, 0xFF383C, 0x34C759, 0xFFCC00]
        for (row, line) in [(from: 40.0, control: 108.0), (from: 92, control: 144)].enumerated() {
            context.stroke(Path(svg: "M-10 \(line.from) Q200 \(line.control) 410 \(line.from)"), with: .color(.black.opacity(0.35)), lineWidth: 1.5)
            for index in 0 ... 10 {
                let point = sag((Double(index) + 0.5) / 11, from: line.from, control: line.control)
                var flag = context
                flag.translateBy(x: point.x, y: point.y)
                flag.rotate(by: .degrees(Double(index - 5) * 1.4))
                flag.fill(Path(CGRect(x: -12, y: 0, width: 24, height: 30)), with: .color(Color(hex: colors[(index + row) % colors.count])))
            }
        }
    }

    private func number(_ value: Int, on color: Int, _ context: GraphicsContext) {
        background(color, context)
        let yellow = 0xFFCC00, white = 0xFFFFFF
        for (x, y, radius, color) in [
            (60.0, 60.0, 5.0, yellow), (110, 40, 3, white), (330, 52, 6, yellow), (360, 110, 3, white),
            (40, 150, 3, white), (300, 240, 4, yellow), (80, 236, 5, white),
        ] { dot(x, y, radius, color, context) }
        let text = Text(DigitScript.devanagari.format(value)).font(.system(size: 112, weight: .bold)).foregroundStyle(.white)
        context.draw(text, at: CGPoint(x: 200, y: 148))
        context.fill(Path(roundedRect: CGRect(x: 150, y: 214, width: 100, height: 6), cornerRadius: 3), with: .color(Color(hex: yellow)))
    }

    /// A point on the string that hangs across the board, `part` of the way along.
    private func sag(_ part: Double, from height: Double, control: Double) -> CGPoint {
        let rest = 1 - part
        return CGPoint(x: -10 + 420 * part, y: rest * rest * height + 2 * rest * part * control + part * part * height)
    }

    private func background(_ color: Int, _ context: GraphicsContext) {
        context.fill(Path(CGRect(origin: .zero, size: Self.board)), with: .color(Color(hex: color)))
    }

    private func fill(_ svg: String, _ color: Int, _ context: GraphicsContext) {
        context.fill(Path(svg: svg), with: .color(Color(hex: color)))
    }

    private func dot(_ x: Double, _ y: Double, _ radius: Double, _ color: Int, _ context: GraphicsContext) {
        context.fill(circle(x, y, radius), with: .color(Color(hex: color)))
    }

    private func circle(_ x: Double, _ y: Double, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }
}
