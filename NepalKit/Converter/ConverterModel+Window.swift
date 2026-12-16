// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore

extension ConverterModel {
    /// The input date in both calendars, when it converts.
    var pair: (bikramSambat: BikramSambatDate, gregorian: GregorianDate)? {
        switch direction {
        case .bsToAD: GregorianDate(bsDate, in: AppData.dataset).map { (bsDate, $0) }
        case .adToBS: BikramSambatDate(adDate, in: AppData.dataset).map { ($0, adDate) }
        }
    }

    /// Both dates in English or in Nepali, to paste elsewhere.
    func copyText(nepali: Bool) -> String? {
        guard let pair else { return nil }
        let settings = nepali ? DisplaySettings(digits: .devanagari, monthNames: .nepali) : DisplaySettings(digits: .latin, monthNames: .transliterated)
        return "\(pair.bikramSambat.formatted(settings)) · \(pair.gregorian.formatted(digits: settings.digits))"
    }

    func copy(nepali: Bool, to pasteboard: NSPasteboard = .general) {
        guard let text = copyText(nepali: nepali) else { return }
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    func calendarEvent(settings: DisplaySettings) -> CalendarEvent? {
        guard let pair else { return nil }
        return CalendarEvent(title: pair.bikramSambat.formatted(settings), notes: pair.gregorian.formatted(digits: settings.digits),
                             date: pair.gregorian)
    }
}
