// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI
import WatchKit

@main
struct NepalKitWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            WatchRootView()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await WatchReminderScheduler.reschedule() }
            }
        }
    }
}
