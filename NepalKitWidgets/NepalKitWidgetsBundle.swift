// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI
import WidgetKit

@main
struct NepalKitWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        CountdownWidget()
        CopyTodayControl()
        NepalTimeControl()
        QuickConvertControl()
    }
}
