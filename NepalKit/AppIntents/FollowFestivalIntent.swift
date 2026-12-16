// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents

/// "Remind me about Maghe Sankranti": follows a festival, so NepalKit reminds
/// you two days before it.
struct FollowFestivalIntent: AppIntent {
    static let title: LocalizedStringResource = "Remind me about a festival"

    static var description: IntentDescription {
        IntentDescription("Follows a festival, so NepalKit reminds you two days before it, every year.")
    }

    static let supportedModes: IntentModes = .background

    @Parameter(title: "Festival")
    var festival: FestivalEntity

    /// The app's festivals, set at launch.
    @MainActor static var festivals: FestivalsModel?

    static var parameterSummary: some ParameterSummary { Summary("Remind me about \(\.$festival)") }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let festivals = Self.festivals, festivals.follow(named: festival.id) else {
            throw SiriIntentError(dialog: "NepalKit doesn't have a date for \(festival.id) yet.")
        }
        return .result(dialog: "NepalKit will remind you two days before \(festival.id).")
    }
}
