// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// A form gives a labelled field right-aligned text, where a typed space doesn't show
/// until the next letter, so the label is the placeholder instead.
struct FormTextField: View {
    let label: String
    @Binding var text: String
    var axis: Axis = .horizontal

    var body: some View {
        TextField(label, text: $text, prompt: Text(label), axis: axis)
            .labelsHidden()
            .multilineTextAlignment(.leading)
            .accessibilityLabel(label)
    }
}
