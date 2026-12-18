// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import CoreText
import NepalKitCore
import SwiftUI

/// Puts today's Bikram Sambat date on the Dock icon, the way Calendar does.
/// The app draws it while running and the Dock tile plug-in while it isn't,
/// both from this file (NepalKitDockTile/DockTile.swift links here).
/// The artwork (DockBackground, DockPage) is drawn on the macOS icon grid.
@MainActor
enum DockTile {
    /// The month and day the icon shows, in Nepali, or nil outside the dataset.
    static func face(now: Date, timeZone: TimeZone, in dataset: CalendarDataset) -> (month: String, day: String)? {
        BikramSambatDate.today(now: now, timeZone: timeZone, in: dataset).map {
            (BikramSambatDate.monthName($0.month, style: .nepali), DigitScript.devanagari.format($0.day))
        }
    }

    /// The page's inset from the rounded square on every side, in the logo's
    /// 100-unit grid; the page fills the rest.
    static let pageInset: CGFloat = 15

    /// How far DockBackground is raised, in grid units, so its light top band
    /// still ends at the page's sides just under the month, as in the design
    /// (whose page sat at 19, 21). Worked out for a `pageInset` of 15.
    static let bandLift: CGFloat = 4.7

    /// The icon with `month` and `day` on its page, at 1024 points, with the
    /// artwork from `bundle`'s asset catalog.
    static func image(month: String, day: String, artwork bundle: Bundle = .main) -> NSImage {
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
            drawArtwork(month: month, day: day, in: frame, artwork: bundle)
            NSGraphicsContext.restoreGraphicsState()
            return true
        }
    }

    /// The artwork filling `frame` (the logo's 100-unit grid), in a flipped
    /// context, unclipped: the Watch and site icons are drawn from it too.
    static func drawArtwork(month: String, day: String, in frame: NSRect, artwork bundle: Bundle) {
        let unit = frame.width / 100
        bundle.image(forResource: "DockBackground")?.draw(in: NSRect(
            x: frame.minX, y: frame.minY - bandLift * unit, width: frame.width, height: frame.height + bandLift * unit
        ))
        // DockPage draws a 62-unit page at (19, 21); scale and move it so
        // the page sits `pageInset` from every edge.
        let scale = (100 - 2 * pageInset) / 62
        let pageTop = frame.minY + pageInset * unit
        bundle.image(forResource: "DockPage")?.draw(in: NSRect(
            x: frame.minX + (pageInset - 19 * scale) * unit, y: pageTop - 21 * scale * unit,
            width: 100 * scale * unit, height: 100 * scale * unit
        ))
        draw(month, font: "KohinoorDevanagari-Bold", size: 10 * scale * unit, color: .white,
             at: CGPoint(x: frame.midX, y: pageTop + 11.5 * scale * unit))
        draw(day, font: "KohinoorDevanagari-Semibold", size: 36 * scale * unit, color: NSColor(red: 0.114, green: 0.114, blue: 0.122, alpha: 1),
             at: CGPoint(x: frame.midX, y: pageTop + 52 * scale * unit))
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

#Preview("Widest months, two-digit days") {
    Grid {
        GridRow {
            ForEach(["बैशाख", "कात्तिक", "मंसिर"], id: \.self) { month in
                Image(nsImage: DockTile.image(month: month, day: "३२")).resizable().frame(width: 200, height: 200)
            }
        }
        GridRow {
            ForEach(["जेठ", "साउन", "चैत"], id: \.self) { month in
                Image(nsImage: DockTile.image(month: month, day: "२९")).resizable().frame(width: 200, height: 200)
            }
        }
    }
}
