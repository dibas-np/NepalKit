// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreGraphics
import CoreTransferable
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A picture dropped, pasted or picked from Photos.
nonisolated struct PaperPicture: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { PaperPicture(data: $0) }
        FileRepresentation(importedContentType: .image) { PaperPicture(data: try Data(contentsOf: $0.file)) }
    }

    /// The picture upright: a phone photo's EXIF orientation applied, so its
    /// text reaches Vision the right way up.
    var image: CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Self.longestSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Big enough for Vision to read a page, small enough to read it quickly.
    static let longestSide = 4096
}
