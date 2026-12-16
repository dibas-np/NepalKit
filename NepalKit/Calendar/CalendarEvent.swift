// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// An all-day event NepalKit adds to Apple Calendar for a day.
struct CalendarEvent: Equatable {
    let title: String
    let notes: String
    let date: GregorianDate
}
