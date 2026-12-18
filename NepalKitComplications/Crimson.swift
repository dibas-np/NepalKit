// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI
import WidgetKit

/// The design's crimson accent: the system red on full-colour faces, the face's
/// tint on tinted ones, and dimmed to 40% while the watch is dimmed (Always On).
struct Crimson: ViewModifier {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    static let dimmedOpacity = 0.4

    func body(content: Content) -> some View {
        content
            .foregroundStyle(.red.opacity(isLuminanceReduced ? Self.dimmedOpacity : 1))
            .widgetAccentable()
    }
}

extension View {
    func crimson() -> some View { modifier(Crimson()) }
}
