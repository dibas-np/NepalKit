// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import SwiftUI
import WatchKit

@main
struct NepalKitWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var scenePhase

    init() {
        WatchSettings.moveSettings(from: .standard, to: WatchSettings.store)
    }

    var body: some Scene {
        WindowGroup {
            WatchRootView()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                WatchSyncedData.shared.reload()
                WatchAppDelegate.saveEventDays()
                Task { await WatchReminderScheduler.reschedule() }
            }
        }
    }
}
