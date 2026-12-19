// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A nepalkit:// link that opens part of the app, from a notification or a widget.
public enum AppLink: Equatable, Sendable {
    /// The calendar window on a Bikram Sambat date: nepalkit://calendar/2083-09-06.
    case calendar(BikramSambatDate)
    /// The Date Converter window: nepalkit://converter.
    case converter

    public static let scheme = "nepalkit"
    public static let calendarHost = "calendar"
    public static let converterHost = "converter"

    public var url: URL {
        let path = switch self {
        case .calendar(let date): "\(Self.calendarHost)/\(date.year)-\(date.month)-\(date.day)"
        case .converter: Self.converterHost
        }
        guard let url = URL(string: "\(Self.scheme)://\(path)") else { preconditionFailure("Invalid app link \(path)") }
        return url
    }

    public init?(_ url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        switch url.host() {
        case Self.converterHost:
            self = .converter
        case Self.calendarHost:
            let parts = url.lastPathComponent.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { return nil }
            let date = BikramSambatDate(year: parts[0], month: parts[1], day: parts[2])
            guard GregorianDate(date) != nil else { return nil }
            self = .calendar(date)
        default:
            return nil
        }
    }
}
