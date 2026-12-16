// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// The Watch app's five pages, swiped vertically: Today, Month, Convert,
/// Festivals and Family.
struct WatchRootView: View {
    enum Page: Hashable {
        case today, month, convert, festivals, family
    }

    @State var page = Page.today

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                TodayView().tag(Page.today)
                MonthPage().tag(Page.month)
                ConvertPage().tag(Page.convert)
                FestivalsPage().tag(Page.festivals)
                FamilyPage().tag(Page.family)
            }
            .tabViewStyle(.verticalPage)
        }
    }
}

#Preview("Watch app") { WatchRootView() }
#Preview("Watch app, Festivals") { WatchRootView(page: .festivals) }
// Scrolling pages preview without their NavigationStack: the watchOS 27 preview
// crashes on any scrolling view with a navigation title.
#Preview("Month") { MonthPage() }
#Preview("Convert") { NavigationStack { ConvertPage() } }
#Preview("Festivals") { FestivalsPage() }
