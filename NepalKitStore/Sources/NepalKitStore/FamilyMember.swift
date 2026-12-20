// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import SwiftData

/// Someone whose time NepalKit keeps beside Nepal Time, in family clocks.
@Model
public final class FamilyMember {
    public var name: String = ""
    public var city: String = ""
    public var timeZoneIdentifier: String = "Asia/Kathmandu"
    /// Their place in the list, lowest first.
    public var order: Int = 0
    public var createdAt: Date = Date.now

    public init(name: String, city: String, timeZone: TimeZone, order: Int = 0) {
        self.name = name
        self.city = city
        timeZoneIdentifier = timeZone.identifier
        self.order = order
    }

    public var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .nepal
    }
}
