// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// The crimson card that says what day it is, in crimson-tinted Liquid Glass.
struct DateCard: View {
    let caption: String
    let title: String
    let subtitle: String
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(caption)
                .font(.subheadline.weight(.semibold))
                .opacity(0.85)
            Text(title)
                .font(.largeTitle)
                .bold()
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle)
                .font(.headline)
            if let footnote {
                Text(footnote)
                    .font(.subheadline)
                    .opacity(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glassEffect(.regular.tint(.crimson), in: .rect(cornerRadius: 20))
    }
}
