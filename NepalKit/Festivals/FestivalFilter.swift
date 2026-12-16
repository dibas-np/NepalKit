// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// Which festivals the list shows.
enum FestivalFilter: String, CaseIterable, Identifiable {
    case all
    case holidays
    case following

    var id: Self { self }

    var title: String {
        switch self {
        case .all: Strings.allFestivalsFilter
        case .holidays: Strings.holidaysFilter
        case .following: Strings.followingFilter
        }
    }
}
