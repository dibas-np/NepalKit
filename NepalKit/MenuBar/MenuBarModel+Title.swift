// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore

extension MenuBarModel {
    func title(
        settings: DisplaySettings,
        in dataset: CalendarDataset = AppData.dataset,
        updateAvailable: Bool = false
    ) -> String {
        let text = formatMenuBarTitle(now: now, timeZone: timeZone, format: format, settings: settings, in: dataset)
            ?? Strings.menuBarBeyondRange
        return updateAvailable ? Strings.menuBarUpdateMarker + text : text
    }

    /// What the label would say in `style`, for the style picker.
    func title(for style: MenuBarLabelStyle, settings: DisplaySettings, in dataset: CalendarDataset = AppData.dataset) -> String {
        var sample = format
        sample.style = style
        return formatMenuBarTitle(now: now, timeZone: timeZone, format: sample, settings: settings, in: dataset)
            ?? Strings.menuBarBeyondRange
    }

    /// Today's moon phase glyph, when the label shows it.
    func moonPhase(newDayStart: NewDayStart = .midnight, in dataset: CalendarDataset = AppData.dataset) -> Symbols? {
        todayTithi(newDayStart: newDayStart, in: dataset).map(MoonPhaseGlyph.symbol(for:))
    }

    private func todayTithi(newDayStart: NewDayStart, in dataset: CalendarDataset) -> Tithi? {
        guard format.showsMoonPhase else { return nil }
        return newDayStart.panchang(now: now, timeZone: timeZone, in: dataset)?.tithi
    }

    func spokenTitle(
        settings: DisplaySettings,
        newDayStart: NewDayStart = .midnight,
        in dataset: CalendarDataset = AppData.dataset,
        updateAvailable: Bool = false
    ) -> String {
        let date = SpokenDate.menuBarDate(now: now, timeZone: timeZone, format: format, monthNames: settings.monthNames, in: dataset)
        let tithi = todayTithi(newDayStart: newDayStart, in: dataset).map { $0.fullName(style: settings.monthNames) }
        return SpokenDate.menuBar(
            spokenDate: date.map { date in tithi.map { "\(date), \($0)" } ?? date },
            dataset: dataset,
            updateAvailable: updateAvailable
        )
    }

    /// Puts today's full Bikram Sambat date on the pasteboard.
    func copyToday(settings: DisplaySettings, in dataset: CalendarDataset = AppData.dataset, to pasteboard: NSPasteboard = .general) {
        guard let today = BikramSambatDate.today(now: .now, timeZone: timeZone, in: dataset) else { return }
        pasteboard.clearContents()
        pasteboard.setString(today.formatted(settings), forType: .string)
    }

    var labelStyle: MenuBarLabelStyle {
        get { format.style }
        set { saveFormat { $0.style = newValue } }
    }

    /// What sits beside the date: nothing, the NepalKit icon or the moon phase.
    var besideDate: MenuBarBesideDate {
        get { showsMoonPhase ? .moonPhase : showsCalendarIcon ? .appIcon : .none }
        set {
            saveFormat {
                $0.showsMoonPhase = newValue == .moonPhase
                $0.showsCalendarIcon = newValue == .appIcon
            }
        }
    }

    /// The moon phase and the NepalKit icon share the label's one image, so
    /// turning on either turns off the other.
    var showsMoonPhase: Bool {
        get { format.showsMoonPhase }
        set {
            saveFormat {
                $0.showsMoonPhase = newValue
                if newValue { $0.showsCalendarIcon = false }
            }
        }
    }

    var showsCalendarIcon: Bool {
        get { format.showsCalendarIcon }
        set {
            saveFormat {
                $0.showsCalendarIcon = newValue
                if newValue { $0.showsMoonPhase = false }
            }
        }
    }

    var showsWeekday: Bool {
        get { format.showsWeekday }
        set { saveFormat { $0.showsWeekday = newValue } }
    }

    var showsYear: Bool {
        get { format.showsYear }
        set { saveFormat { $0.showsYear = newValue } }
    }

    var showsTime: Bool {
        get { format.showsTime }
        set { saveFormat { $0.showsTime = newValue } }
    }

    var usesTwentyFourHourClock: Bool {
        get { format.usesTwentyFourHourClock }
        set { saveFormat { $0.usesTwentyFourHourClock = newValue } }
    }

    var showsSeconds: Bool {
        get { format.showsSeconds }
        set { saveFormat { $0.showsSeconds = newValue } }
    }

    private func saveFormat(_ change: (inout MenuBarFormat) -> Void) {
        var changed = format
        change(&changed)
        save(changed)
    }
}
