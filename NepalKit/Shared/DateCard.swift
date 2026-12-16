// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// The crimson card that says what day it is. It's a solid fill, not glass,
/// because it sits on glass surfaces; in Dark Mode it deepens so it never glows.
struct DateCard: View {
    let caption: String
    let title: String
    let subtitle: String
    var footnote: String?
    @Environment(\.colorScheme) private var colorScheme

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
        .background(fill, in: .rect(cornerRadius: 20))
    }

    private var fill: LinearGradient {
        let base = Color.crimson
        let bottom = base.mix(with: .black, by: colorScheme == .dark ? 0.45 : 0.15)
        let top = colorScheme == .dark ? base.mix(with: .black, by: 0.2) : base
        return LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
    }
}
