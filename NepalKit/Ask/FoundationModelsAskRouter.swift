// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import FoundationModels
import NepalKitCore
import NepalKitTools

/// Apple's on-device model as Ask NepalKit's router. Never the cloud model.
/// It fills in a form about the question; AskRoute checks it and NepalKit
/// works out the answer.
nonisolated struct FoundationModelsAskRouter: AskRouter {
    /// Nil whenever Apple Intelligence is off or its model isn't ready.
    func route(_ question: String, festivals: [String]) async -> AskRoute? {
        guard SystemLanguageModel.default.isAvailable else { return nil }
        let session = LanguageModelSession(instructions: Self.instructions(festivals: festivals))
        return try? await session.respond(to: question, generating: AskReading.self).content.route
    }

    private static func instructions(festivals: [String]) -> String {
        """
        You read one question about the Nepali calendar and fill in the form. Never answer the question and never \
        work out a date: only say what is asked, copying any numbers exactly as the question writes them, and leave \
        out what it doesn't say. Bikram Sambat (BS) months: 1 Baisakh, 2 Jestha, 3 Ashar, 4 Shrawan, 5 Bhadra, \
        6 Ashoj, 7 Kartik, 8 Mangsir, 9 Poush, 10 Magh, 11 Falgun, 12 Chaitra. A festival must be one of: \
        \(festivals.joined(separator: "; ")).
        """
    }
}

@Generable
nonisolated struct AskReading {
    @Generable
    enum Kind {
        case date, daysFromToday, daysUntil, tithi, nextTithi, festival, upcomingFestivals, somethingElse
    }

    @Generable
    enum Calendar { case bikramSambat, gregorian }

    @Generable
    enum Half { case shukla, krishna }

    @Guide(description: "What the question asks for")
    var kind: Kind
    @Guide(description: "The calendar of a date the question names")
    var calendar: Calendar?
    var year: Int?
    @Guide(description: "The month of a date the question names, 1 to 12")
    var month: Int?
    @Guide(description: "The day of the month of a date the question names")
    var day: Int?
    @Guide(description: "Days from today, negative for the past")
    var daysFromToday: Int?
    @Guide(description: "For a tithi: its day in the paksha, 1 to 15, with Purnima and Aunsi as 15")
    var tithiDay: Int?
    var paksha: Half?
    @Guide(description: "For a yearly tithi: the lunar month, 1 to 12, named like the BS months")
    var lunarMonth: Int?
    @Guide(description: "The festival's name, exactly as listed")
    var festival: String?

    var route: AskRoute? {
        let kind: AskRoute.Kind? = switch self.kind {
        case .date: .date
        case .daysFromToday: .daysFromToday
        case .daysUntil: .daysUntil
        case .tithi: .tithi
        case .nextTithi: .nextTithi
        case .festival: .festival
        case .upcomingFestivals: .upcoming
        case .somethingElse: nil
        }
        return kind.map {
            AskRoute(
                kind: $0, calendar: calendar.map { $0 == .bikramSambat ? .bikramSambat : .gregorian },
                year: year, month: month, day: day, days: daysFromToday, tithiDay: tithiDay,
                paksha: paksha.map { $0 == .shukla ? .shukla : .krishna }, lunarMonth: lunarMonth, festival: festival
            )
        }
    }
}
