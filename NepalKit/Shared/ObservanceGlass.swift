// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

extension View {
    /// Liquid Glass tinted with what a chip marks, readable in either appearance.
    func observanceGlass(_ kind: ObservanceKind, opacity: Double, in shape: some Shape) -> some View {
        modifier(ObservanceGlass(kind: kind, opacity: opacity, shape: shape))
    }
}

private struct ObservanceGlass<GlassShape: Shape>: ViewModifier {
    let kind: ObservanceKind
    let opacity: Double
    let shape: GlassShape
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.glassEffect(.regular.tint(kind.tint(for: colorScheme).opacity(opacity)), in: shape)
    }
}
