// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// A day drawn as a card to share as an image: its Bikram Sambat and Gregorian
/// dates, tithi and festivals. Drawn on a plain background, since an image
/// can't carry Liquid Glass.
struct DayShareCard: View {
    let detail: MonthGridDayDetail
    let tithi: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(detail.bikramSambat)
                .font(.largeTitle)
                .bold()
                .foregroundStyle(Color.today)
            Text(detail.gregorian)
                .font(.title3)
            if let tithi {
                Text(tithi)
                    .foregroundStyle(.secondary)
            }
            ForEach(detail.festivals, id: \.self) { festival in
                Text(festival)
                    .font(.headline)
            }
            Text(Strings.appName)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.top, 8)
        }
        .padding(24)
        .frame(width: 360, alignment: .leading)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    /// The card as PNG data, at `scale`.
    func png(scale: CGFloat = 2) -> Data? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = scale
        return renderer.cgImage.flatMap { NSBitmapImageRep(cgImage: $0).representation(using: .png, properties: [:]) }
    }
}

/// A day's card to share, drawn as a PNG only when it is shared.
nonisolated struct DaySharePicture: Transferable {
    let detail: MonthGridDayDetail
    let tithi: String?

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { picture in
            try await MainActor.run {
                guard let png = DayShareCard(detail: picture.detail, tithi: picture.tithi).png() else { throw CocoaError(.fileWriteUnknown) }
                return png
            }
        }
    }
}
