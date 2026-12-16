// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import UserNotifications

/// Reminders through the system's notifications.
final class UserNotificationScheduler: ReminderScheduling {
    static let openMonthAction = "nepalkit.open-month"
    private let center = UNUserNotificationCenter.current()

    init() {
        let open = UNNotificationAction(identifier: Self.openMonthAction, title: Strings.openMonthAction, options: [.foreground])
        center.setNotificationCategories(Set(ReminderCategory.allCases.map {
            UNNotificationCategory(identifier: $0.identifier, actions: [open], intentIdentifiers: [], options: [])
        }))
    }

    func isAuthorized() async -> Bool? {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: nil
        case .denied: false
        default: true
        }
    }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func replace(with requests: [ReminderRequest]) async {
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("nepalkit.") }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        for request in requests {
            let content = UNMutableNotificationContent()
            content.title = request.title
            content.body = request.body
            content.categoryIdentifier = request.category.identifier
            content.interruptionLevel = request.isTimeSensitive ? .timeSensitive : .active
            content.userInfo = ["link": request.link.absoluteString]
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: request.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "nepalkit.\(request.id)", content: content, trigger: trigger))
        }
    }
}
