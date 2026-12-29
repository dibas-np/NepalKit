// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

struct AppleEventForm: Equatable {
    var title: String
    var location: String
    var notes: String
    var date: BikramSambatDate

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
}
