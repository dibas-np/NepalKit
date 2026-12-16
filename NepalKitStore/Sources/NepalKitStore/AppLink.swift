// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A nepalkit:// link that opens part of the app, from a notification or a widget.
public enum AppLink: Equatable, Sendable {
    /// The calendar window on a Bikram Sambat date: nepalkit://calendar/2083-09-06.
    case calendar(BikramSambatDate)

    public static let scheme = "nepalkit"
    public static let calendarHost = "calendar"

    public var url: URL {
        switch self {
        case .calendar(let date):
            // swiftlint:disable:next force_unwrapping
            URL(string: "\(Self.scheme)://calendar/\(date.year)-\(date.month)-\(date.day)")!
        }
    }

    public init?(_ url: URL) {
        guard url.scheme == Self.scheme, url.host() == Self.calendarHost else { return nil }
        let parts = url.lastPathComponent.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        self = .calendar(BikramSambatDate(year: parts[0], month: parts[1], day: parts[2]))
    }
}
