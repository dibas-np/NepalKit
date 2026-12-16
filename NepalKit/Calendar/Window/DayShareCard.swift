// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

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

    /// The card as an image, at the screen's scale.
    func image(scale: CGFloat = 2) -> Image? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = scale
        return renderer.nsImage.map { Image(nsImage: $0) }
    }
}
