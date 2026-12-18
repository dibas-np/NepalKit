// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import ImageIO
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

/// A reader that "sees" the lines a test gives it.
private struct FakePaperReader: PaperReader {
    let lines: [String]
    func lines(in image: CGImage) async throws -> [String] { lines }
}

/// A reader that reads nothing until the test lets it finish.
private struct HeldPaperReader: PaperReader {
    let release: AsyncStream<Void>
    func lines(in image: CGImage) async throws -> [String] {
        for await _ in release { break }
        return []
    }
}

@MainActor
struct PaperImportTests {
    /// Wednesday, 1 Poush 2083.
    private func model(_ lines: [String]) throws -> PaperImportModel {
        let now = try TestDates.utc(2026, 12, 16, 6, 0)
        return PaperImportModel(reader: FakePaperReader(lines: lines), timeZone: { .nepal }, now: { now })
    }

    /// A white picture with `lines` written on it, as PNG.
    private func picture(_ lines: [String]) throws -> PaperPicture {
        let size = NSSize(width: 1200, height: 140 * lines.count + 80)
        let image = NSImage(size: size, flipped: true) { rect in
            NSColor.white.setFill()
            rect.fill()
            let font = NSFont(name: "KohinoorDevanagari-Regular", size: 64) ?? .systemFont(ofSize: 64)
            for (index, line) in lines.enumerated() {
                (line as NSString).draw(at: NSPoint(x: 40, y: 40 + 140 * index), withAttributes: [.font: font, .foregroundColor: NSColor.black])
            }
            return true
        }
        let png = try #require(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:))?.representation(using: .png, properties: [:]))
        return PaperPicture(data: png)
    }

    @Test func theDatesOnAPictureBecomeEventsToConfirm() async throws {
        let paper = try model(["शुभ विवाह", "माघ १५ गते शनिबार", "Mehendi: 13 Magh 2083"])
        await paper.read(try picture(["any"]))
        #expect(paper.isShowing && !paper.isReading && !paper.foundNothing)
        #expect(paper.candidates.map(\.title) == ["शुभ विवाह", "Mehendi"])
        #expect(paper.candidates.map(\.date) == [BikramSambatDate(year: 2083, month: 10, day: 15), BikramSambatDate(year: 2083, month: 10, day: 13)])
        paper.candidates[1].isIncluded = false
        paper.addsToAppleCalendar = true
        let drafts = paper.chosenDrafts()
        #expect(drafts.map(\.trimmedTitle) == ["शुभ विवाह"] && drafts.allSatisfy(\.addsToAppleCalendar))
        paper.dismiss()
        #expect(!paper.isShowing && paper.candidates.isEmpty)
    }

    @Test func aSlowReadSaysWhyUntilItEnds() async throws {
        let now = try TestDates.utc(2026, 12, 16, 6, 0)
        let (release, finish) = AsyncStream<Void>.makeStream()
        let paper = PaperImportModel(reader: HeldPaperReader(release: release), timeZone: { .nepal }, now: { now }, slowAfter: .milliseconds(20))
        let picture = try picture(["any"])
        let reading = Task { await paper.read(picture) }
        for _ in 0 ..< 500 where !paper.isSlow { try await Task.sleep(for: .milliseconds(10)) }
        #expect(paper.isReading && paper.isSlow)
        finish.yield()
        finish.finish()
        await reading.value
        #expect(!paper.isReading && !paper.isSlow)
        let quick = try model(["Dear friends"])
        await quick.read(picture)
        #expect(!quick.isSlow)
    }

    @Test func aPictureWithNoDatesSaysSo() async throws {
        let paper = try model(["Dear friends"])
        await paper.read(try picture(["any"]))
        #expect(paper.foundNothing)
        await paper.read(nil)
        #expect(paper.foundNothing && paper.candidates.isEmpty)
        #expect(PaperPicture(data: Data("not a picture".utf8)).image == nil)
        #expect(paper.candidates.allSatisfy { !$0.line.isEmpty })
    }

    @Test func aPhoneHeldUprightIsReadUpright() throws {
        // A 300×100 JPEG tagged "rotate 90°", as an iPhone saves a portrait photo.
        let context = try #require(CGContext(data: nil, width: 300, height: 100, bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let raw = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, raw, [kCGImagePropertyOrientation: 6] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        let upright = try #require(PaperPicture(data: data as Data).image)
        #expect(upright.width == 100 && upright.height == 300)
    }

    @Test func visionReadsAnInvitationInBothScripts() async throws {
        let picture = try picture(["Wedding Reception", "Saturday, 15 Magh 2083", "२०८३ साल माघ १६ गते"])
        let image = try #require(picture.image)
        let lines = try await VisionPaperReader().lines(in: image)
        #expect(lines.first?.contains("Wedding") == true)
        #expect(lines.contains { $0.contains("15 Magh 2083") })
        #expect(lines.contains { $0.contains("माघ") })
    }

    @Test func confirmedEventsAreSaved() async throws {
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let window = CalendarWindowModel(grid: try MonthGridModel.kartik2083(), personalEvents: events)
        await window.addEvents([EventDraft(date: BikramSambatDate(year: 2083, month: 10, day: 15), title: "Wedding")],
                               settings: DisplaySettings(digits: .latin, monthNames: .transliterated))
        #expect(events.events.map(\.title) == ["Wedding"])
        #expect(Strings.paperAdd(1, digits: .devanagari) == "Add १ Event" && Strings.paperAdd(3, digits: .latin) == "Add 3 Events")
    }
}
