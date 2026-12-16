// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreGraphics
import Foundation
import NepalKitCore
import Vision

/// Reads the lines of text in a picture: Vision in the app, a fake in tests.
protocol PaperReader: Sendable {
    func lines(in image: CGImage) async throws -> [String]
}

/// On-device text recognition, in Devanagari (through Hindi, as Vision has
/// no Nepali) and English, top to bottom.
nonisolated struct VisionPaperReader: PaperReader {
    func lines(in image: CGImage) async throws -> [String] {
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [Locale.Language(identifier: "hi-IN"), Locale.Language(identifier: "en-US")]
        request.usesLanguageCorrection = true
        request.customWords = MonthNameStyle.allCases.flatMap { BikramSambatDate.monthNames(style: $0) } + ["गते", "साल", "मिति"]
        let observations = try await request.perform(on: image)
        return observations
            .sorted { ($0.boundingBox.origin.y, -$0.boundingBox.origin.x) > ($1.boundingBox.origin.y, -$1.boundingBox.origin.x) }
            .compactMap { $0.topCandidates(1).first?.string }
    }
}
