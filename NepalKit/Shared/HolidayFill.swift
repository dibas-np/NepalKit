// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct HolidayFill<Outline: InsettableShape>: View {
    let shape: Outline
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiatesWithoutColor
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        shape.fill(.holidayFill)
            .strokeBorder(.holiday, lineWidth: differentiatesWithoutColor || contrast == .increased ? 1 : 0)
    }
}
