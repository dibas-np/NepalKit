// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI
import WidgetKit

@main
struct NepalKitComplicationsBundle: WidgetBundle {
    var body: some Widget {
        TodayComplication()
        MonthRingComplication()
        NepalTimeComplication()
        NextFestivalComplication()
    }
}
