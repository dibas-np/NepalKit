// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct StarPromptCard: View {
    let star: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Strings.starPrompt)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button(Strings.starLabel, systemImage: Symbols.star.rawValue, action: star)
                Button(Strings.notNowLabel, action: dismiss)
            }
            .buttonStyle(.glass)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
#Preview("Star prompt") {
    StarPromptCard(star: {}, dismiss: {}).padding().frame(width: PopoverView.popoverWidth)
}
#endif
