// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreGraphics
import CoreText
import Foundation
import NepalKitCore
import Vision

/// Reads the lines of text in a picture: Vision in the app, a fake in tests.
protocol PaperReader: Sendable {
    func lines(in image: CGImage) async throws -> [String]
    /// Gets ready ahead of the first picture, when that is slow.
    func prepare() async
}

extension PaperReader {
    func prepare() async {}
}

/// On-device text recognition, in Devanagari (through Hindi, as Vision has
/// no Nepali) and English, top to bottom.
nonisolated struct VisionPaperReader: PaperReader {
    func lines(in image: CGImage) async throws -> [String] {
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [Locale.Language(identifier: "hi-IN"), Locale.Language(identifier: "en-US")]
        request.usesLanguageCorrection = true
        request.customWords = MonthNameStyle.allCases.flatMap { BikramSambatDate.monthNames(style: $0) } + ["गते", "साल", "मिति"]
        let observations = try await Performance.measure("Read picture") { try await request.perform(on: image) }
        return observations
            .sorted { ($0.boundingBox.origin.y, -$0.boundingBox.origin.x) > ($1.boundingBox.origin.y, -$1.boundingBox.origin.x) }
            .compactMap { $0.topCandidates(1).first?.string }
    }

    /// Reads a line of Devanagari drawn here. When macOS hasn't read
    /// Devanagari for a while, the first read takes 30 to 60 seconds while it
    /// loads its recognition model; this makes that happen before the
    /// person's own picture rather than during it.
    func prepare() async {
        let font = CTFontCreateWithName("KohinoorDevanagari-Regular" as CFString, 48, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(
            string: "माघ १५ गते", attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]
        ))
        guard let context = CGContext(data: nil, width: 480, height: 96, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return }
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 480, height: 96))
        context.textPosition = CGPoint(x: 24, y: 30)
        CTLineDraw(line, context)
        guard let image = context.makeImage() else { return }
        _ = try? await lines(in: image)
    }
}
