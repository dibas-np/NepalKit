// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// What the menu bar label shows, previewed as it will look there.
struct MenuBarSettingsView: View {
    @Bindable var menuBar: MenuBarModel
    @Bindable var settings: DisplaySettingsModel
    let updateAvailable: Bool

    var body: some View {
        Form {
            Section(Strings.previewSection) {
                MenuBarPreview(
                    menuBar: menuBar, settings: settings.settings, newDayStart: settings.newDayStart,
                    updateAvailable: updateAvailable
                )
            }

            Section {
                Picker(Strings.dateStyleLabel, selection: $menuBar.labelStyle) {
                    ForEach(MenuBarLabelStyle.allCases, id: \.self) { style in
                        Text(menuBar.title(for: style, settings: settings.settings)).tag(style)
                    }
                }
                LabeledContent(Strings.alsoShowLabel) {
                    HStack(spacing: 16) {
                        Toggle(Strings.weekdayOption, isOn: $menuBar.showsWeekday)
                        Toggle(Strings.yearOption, isOn: $menuBar.showsYear)
                        Toggle(Strings.timeOption, isOn: $menuBar.showsTime)
                    }
                    .toggleStyle(.checkbox)
                }
                .disabled(menuBar.labelStyle != .date)
                LabeledContent(Strings.timeFormatLabel) {
                    HStack(spacing: 16) {
                        Toggle(Strings.twentyFourHourOption, isOn: $menuBar.usesTwentyFourHourClock)
                        Toggle(Strings.secondsOption, isOn: $menuBar.showsSeconds)
                    }
                    .toggleStyle(.checkbox)
                }
                .padding(.leading, 26)
                .disabled(!menuBar.format.showsClock)
                LabeledContent(Strings.besideDateLabel) {
                    Picker(Strings.besideDateLabel, selection: $menuBar.besideDate) {
                        Text(Strings.besideNone).tag(MenuBarBesideDate.none)
                        Text(Strings.besideAppIcon).tag(MenuBarBesideDate.appIcon)
                        Text(Strings.besideMoonPhase).tag(MenuBarBesideDate.moonPhase)
                    }
                    .pickerStyle(.radioGroup)
                    .horizontalRadioGroupLayout()
                    .labelsHidden()
                }
            } header: {
                Text(Strings.labelSection)
            } footer: {
                Text(Strings.labelFootnote).font(.footnote).foregroundStyle(.secondary)
            }

            Section {
                Picker(selection: $settings.newDayStart) {
                    ForEach(NewDayStart.allCases, id: \.self) { start in
                        Text(Strings.newDayStartTitle(start)).tag(start)
                    }
                } label: {
                    Text(Strings.changeAtLabel)
                    Text(Strings.changeAtDetail)
                }
            } header: {
                Text(Strings.tithiAndMoonSection)
            } footer: {
                Text(Strings.changeAtFootnote).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// A slice of a menu bar with the label in it, the time beside it, and what
/// VoiceOver will say under it.
private struct MenuBarPreview: View {
    let menuBar: MenuBarModel
    let settings: DisplaySettings
    let newDayStart: NewDayStart
    let updateAvailable: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .underPageBackgroundColor))
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Spacer()
                    Image(systemName: Symbols.wifi.rawValue)
                    Image(systemName: Symbols.battery.rawValue)
                    Group {
                        if let moon = menuBar.moonPhase(newDayStart: newDayStart) {
                            Text("\(Image(systemName: moon.rawValue)) \(preview)")
                        } else {
                            Text(preview)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.white.opacity(0.18), in: .rect(cornerRadius: 5))
                    Text(Date.now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                }
                .font(.callout.weight(.medium).monospacedDigit())
                .padding(.horizontal, 12)
                .frame(height: 26)
                .background(.black.opacity(0.28))
                Spacer(minLength: 0)
            }
            Text(spokenPreview)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding([.leading, .bottom], 8)
        }
        .frame(height: 64)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.menuBarPreviewCaption)
        .accessibilityValue(spokenPreview)
    }

    private var preview: String {
        menuBar.title(settings: settings, in: AppData.dataset, updateAvailable: updateAvailable)
    }

    private var spokenPreview: String {
        menuBar.spokenTitle(settings: settings, newDayStart: newDayStart, in: AppData.dataset, updateAvailable: updateAvailable)
    }
}

#if DEBUG
#Preview("Menu Bar") {
    MenuBarSettingsView(
        menuBar: MenuBarModel(now: AppData.previewInstant, refreshes: false),
        settings: .preview,
        updateAvailable: false
    )
    .formStyle(.grouped)
    .frame(width: 560)
}
#endif
