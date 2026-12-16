// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import CoreText
import NepalKitCore
import SwiftUI

/// Puts today's Bikram Sambat date on the Dock icon, the way Calendar does.
/// The icon's own artwork (DockBackground, DockPage) is drawn on the macOS icon
/// grid, and the month and day are set on the logo's baselines.
@MainActor
enum DockTile {
    /// The month and day the icon shows, in Nepali, or nil outside the dataset.
    static func face(now: Date, timeZone: TimeZone, in dataset: CalendarDataset = AppData.dataset) -> (month: String, day: String)? {
        BikramSambatDate.today(now: now, timeZone: timeZone, in: dataset).map {
            (BikramSambatDate.monthName($0.month, style: .nepali), DigitScript.devanagari.format($0.day))
        }
    }

    /// The icon with `month` and `day` on its page, at 1024 points.
    static func image(month: String, day: String) -> NSImage {
        NSImage(size: NSSize(width: 1024, height: 1024), flipped: true) { _ in
            // The rounded square fills 824 of 1024 points, as macOS icons do;
            // the logo's grid is 100 units across it.
            let frame = NSRect(x: 100, y: 100, width: 824, height: 824)
            let unit = frame.width / 100
            let square = NSBezierPath(roundedRect: frame, xRadius: 22.4 * unit, yRadius: 22.4 * unit)
            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = .black.withAlphaComponent(0.3)
            shadow.shadowBlurRadius = 1.2 * unit * 2
            shadow.shadowOffset = NSSize(width: 0, height: -1.1 * unit)
            shadow.set()
            NSColor.black.setFill()
            square.fill()
            NSGraphicsContext.restoreGraphicsState()
            NSGraphicsContext.saveGraphicsState()
            square.addClip()
            NSImage(named: "DockBackground")?.draw(in: frame)
            NSImage(named: "DockPage")?.draw(in: frame)
            NSGraphicsContext.restoreGraphicsState()
            draw(month, font: "KohinoorDevanagari-Bold", size: 11 * unit, color: .white,
                 at: CGPoint(x: frame.midX, y: frame.minY + 35.5 * unit))
            draw(day, font: "KohinoorDevanagari-Semibold", size: 36 * unit, color: NSColor(red: 0.114, green: 0.114, blue: 0.122, alpha: 1),
                 at: CGPoint(x: frame.midX, y: frame.minY + 76 * unit))
            return true
        }
    }

    /// Draws `text` centred on `point.x` with its baseline at `point.y`, in a flipped context.
    private static func draw(_ text: String, font name: String, size: CGFloat, color: NSColor, at point: CGPoint) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let font = CTFontCreateWithName(name as CFString, size, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color]))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.saveGState()
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: point.x - width / 2, y: point.y)
        CTLineDraw(line, context)
        context.restoreGState()
    }
}

#Preview("Dock icon") {
    Image(nsImage: DockTile.image(month: "पुस", day: "१"))
        .resizable()
        .frame(width: 512, height: 512)
}
