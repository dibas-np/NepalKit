// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

struct FestivalItem: Identifiable, Hashable {
    let date: BikramSambatDate
    let gregorian: GregorianDate
    let festival: Festival
    let isPublicHoliday: Bool

    var id: String { "\(date.year)-\(date.month)-\(date.day)-\(festival.english)" }

    var followKey: String { festival.english }
}
