// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// One festival on one day, as the festivals list shows it.
struct FestivalItem: Identifiable, Hashable {
    let date: BikramSambatDate
    let gregorian: GregorianDate
    let festival: Festival
    /// The day is a nationwide public holiday.
    let isPublicHoliday: Bool

    var id: String { "\(date.year)-\(date.month)-\(date.day)-\(festival.english)" }

    /// What following is keyed on: the festival, whatever year it falls in.
    var followKey: String { festival.english }
}
