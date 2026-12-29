// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

extension View {
    func glassField() -> some View {
        modifier(GlassField())
    }
}

private struct GlassField: ViewModifier {
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .focused($isFocused)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassEffect(in: .capsule)
            .overlay {
                if isFocused { Capsule().strokeBorder(.tint, lineWidth: 1.5) }
            }
    }
}
