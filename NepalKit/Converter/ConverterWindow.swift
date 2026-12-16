// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// The Date Converter window: a conversion to copy or add to Calendar, and date math.
struct ConverterWindow: View {
    static let id = "converter"

    let converter: ConverterModel
    let dateMath: DateMathModel
    let settings: DisplaySettingsModel
    var appleCalendar: AppleCalendarModel?
    @State private var pane = Pane.convert

    enum Pane: Hashable {
        case convert
        case dateMath
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Picker(Strings.converterWindowTitle, selection: $pane) {
                Text(Strings.convertTab).tag(Pane.convert)
                Text(Strings.dateMathTab).tag(Pane.dateMath)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            switch pane {
            case .convert: ConvertPane(converter: converter, settings: settings.settings, appleCalendar: appleCalendar)
            case .dateMath: DateMathPane(model: dateMath, settings: settings.settings)
            }
        }
        .padding()
        .frame(width: 440, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { DockPresence.shared.windowOpened() }
        .onDisappear { DockPresence.shared.windowClosed() }
    }
}

private struct ConvertPane: View {
    let converter: ConverterModel
    let settings: DisplaySettings
    let appleCalendar: AppleCalendarModel?
    @State private var calendarMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ConverterView(model: converter, settings: settings)
            HStack {
                Button(Strings.copyInEnglish) { converter.copy(nepali: false) }
                Button(Strings.copyInNepali) { converter.copy(nepali: true) }
                Button(Strings.addToCalendarLabel) {
                    guard let event = converter.calendarEvent(settings: settings), let appleCalendar else { return }
                    Task { calendarMessage = AppleCalendarModel.message(for: await appleCalendar.add(event)) }
                }
            }
            .disabled(converter.pair == nil)
            if let calendarMessage {
                Text(calendarMessage).font(.callout).foregroundStyle(.secondary)
            }
        }
    }
}

private struct DateMathPane: View {
    @Bindable var model: DateMathModel
    let settings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(Strings.dateMathTab, selection: $model.mode) {
                ForEach(DateMathModel.Mode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            BikramSambatDatePicker(title: model.mode == .age ? Strings.bornLabel : Strings.fromLabel, date: $model.from, settings: settings)
            if model.mode == .addDays {
                Stepper(value: $model.offset, in: -36_500 ... 36_500) {
                    LabeledContent(Strings.daysLabel, value: settings.digits.format(model.offset))
                }
            } else {
                BikramSambatDatePicker(title: model.mode == .age ? Strings.onLabel : Strings.toLabel, date: $model.to, settings: settings)
            }
            if let result = model.result(settings: settings) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.headline).font(.title2).bold()
                    Text(result.detail).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            } else {
                Text(Strings.dateMathOutOfRange).foregroundStyle(.secondary)
            }
            Text(Strings.dateMathFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
#Preview("Date Converter") {
    ConverterWindow(converter: ConverterModel(), dateMath: DateMathModel(), settings: .preview)
}
#endif
