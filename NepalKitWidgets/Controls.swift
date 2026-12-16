// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import AppKit
import NepalKitCore
import NepalKitStore
import SwiftUI
import WidgetKit

/// Copies today's Bikram Sambat date, in the app's date style.
struct CopyTodayIntent: AppIntent {
    static let title: LocalizedStringResource = "Copy Today's Nepali Date"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        let settings = SharedSettings.display()
        guard let today = BikramSambatDate.today(now: .now, timeZone: SharedSettings.timeZone()) else { return .result() }
        await MainActor.run {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(today.formatted(settings), forType: .string)
        }
        return .result()
    }
}

struct CopyTodayControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "NepalKitCopyToday") {
            ControlWidgetButton(action: CopyTodayIntent()) {
                Label(ControlCopy.todayLabel(), systemImage: "doc.on.doc")
                Text(ControlCopy.tapToCopy)
            }
        }
        .displayName("Copy Today's Date")
        .description("Copies today's Bikram Sambat date.")
    }
}

struct NepalTimeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "NepalKitNepalTime") {
            ControlWidgetButton(action: OpenURLIntent(AppLink.calendar(ControlCopy.today).url)) {
                Label(ControlCopy.nepalTime, systemImage: "clock")
                Text(Date.now, style: .time)
                    .environment(\.timeZone, .nepal)
            }
        }
        .displayName("Nepal Time")
        .description("The time in Nepal; opens the calendar.")
    }
}

struct QuickConvertControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "NepalKitQuickConvert") {
            ControlWidgetButton(action: OpenURLIntent(AppLink.converter.url)) {
                Label(ControlCopy.quickConvert, systemImage: "arrow.left.arrow.right")
            }
        }
        .displayName("Quick Convert")
        .description("Opens the Date Converter.")
    }
}

/// The controls' text.
enum ControlCopy {
    static let tapToCopy = "Tap to copy"
    static let nepalTime = "Nepal Time"
    static let quickConvert = "Quick Convert"

    static var today: BikramSambatDate {
        BikramSambatDate.today(now: .now, timeZone: SharedSettings.timeZone()) ?? BikramSambatDate(year: 2083, month: 1, day: 1)
    }

    static func todayLabel() -> String {
        today.formatted(SharedSettings.display(), includesYear: false)
    }
}
