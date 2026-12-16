// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// The card that says what day it is, in red-tinted Liquid Glass. Its text stays
/// fully white: anything fainter falls below 4.5:1 on the red.
struct DateCard: View {
    let caption: String
    let title: String
    let subtitle: String
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(caption)
                .font(.subheadline.weight(.semibold))
            Text(title)
                .font(.largeTitle)
                .bold()
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle)
                .font(.headline)
            if let footnote {
                Text(footnote)
                    .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassEffect(.regular.tint(.todayFill), in: .rect(cornerRadius: 20))
    }
}
