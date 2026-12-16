// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import SwiftUI

/// The Watch app's five pages, swiped vertically: Today, Month, Convert,
/// Festivals and Family.
struct WatchRootView: View {
    @Bindable private var navigation = WatchNavigation.shared
    #if NEPALKIT_WATCH_FIXTURES
    @State private var showsWelcome = false
    #else
    @State private var showsWelcome = WatchWelcome.isNeeded(in: .standard)
    #endif

    var body: some View {
        NavigationStack {
            TabView(selection: $navigation.page) {
                TodayView().tag(WatchNavigation.Page.today)
                MonthPage().tag(WatchNavigation.Page.month)
                ConvertPage().tag(WatchNavigation.Page.convert)
                FestivalsPage().tag(WatchNavigation.Page.festivals)
                FamilyPage().tag(WatchNavigation.Page.family)
            }
            .tabViewStyle(.verticalPage)
        }
        .fullScreenCover(isPresented: $showsWelcome) {
            WelcomeView {
                WatchWelcome.markSeen(in: .standard)
                showsWelcome = false
                Task {
                    await WatchReminderScheduler.requestPermission()
                    await WatchReminderScheduler.reschedule()
                }
            }
        }
    }
}

#Preview("Watch app") { WatchRootView() }
// Scrolling pages preview without their NavigationStack: the watchOS 27 preview
// crashes on any scrolling view with a navigation title.
#Preview("Month") { MonthPage() }
#Preview("Convert") { NavigationStack { ConvertPage() } }
#Preview("Festivals") { FestivalsPage() }
