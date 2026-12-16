// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore

/// The half of the lunar month, as Shortcuts offers it.
nonisolated enum PakshaChoice: String, AppEnum, CaseIterable {
    case shukla
    case krishna

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Paksha", synonyms: ["Lunar fortnight"])

    static let caseDisplayRepresentations: [PakshaChoice: DisplayRepresentation] = [
        .shukla: DisplayRepresentation(title: "Shukla (waxing)", synonyms: ["Shukla", "Sukla", "Waxing", "शुक्ल"]),
        .krishna: DisplayRepresentation(title: "Krishna (waning)", synonyms: ["Krishna", "Krisna", "Waning", "कृष्ण"]),
    ]

    var paksha: Paksha {
        switch self {
        case .shukla: .shukla
        case .krishna: .krishna
        }
    }
}
