// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// The festivals that have their own picture; every other day shows its date.
enum GreetingOccasion: CaseIterable {
    case sankranti
    case dashain
    case tihar
    case lhosar
    case newYear
    case other

    private static let named: [String: GreetingOccasion] = [
        "Maghe Sankranti": .sankranti, "Maghi": .sankranti,
        "Ghatasthapana": .dashain, "Fulpati": .dashain, "Maha Ashtami": .dashain, "Maha Navami": .dashain,
        "Vijaya Dashami (Dashain Tika)": .dashain, "Dashain holiday": .dashain,
        "Kag Tihar": .tihar, "Kukur Tihar": .tihar, "Laxmi Puja": .tihar, "Gai Puja": .tihar, "Govardhan Puja": .tihar,
        "Bhai Tika": .tihar, "Tihar holiday": .tihar,
        "Tamu Lhosar": .lhosar, "Tol Lhosar": .lhosar, "Sonam Lhosar": .lhosar, "Gyalpo Lhosar": .lhosar,
        "Nepali New Year": .newYear,
    ]

    init(_ festival: Festival) {
        self = Self.named[festival.english] ?? .other
    }

    /// Dark enough for the small label on white, and for white text on it.
    var accent: Color {
        switch self {
        case .sankranti: Color(hex: 0xA34A00)
        case .dashain: Color(hex: 0x0062C4)
        case .tihar, .newYear: Color(hex: 0x4B3FD6)
        case .lhosar: Color(hex: 0x00738F)
        case .other: Color(hex: 0xC4161A)
        }
    }
}

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
