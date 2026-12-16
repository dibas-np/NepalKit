// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import PhotosUI
import SwiftUI

struct CalendarToolbar: ToolbarContent {
    @Bindable var model: CalendarWindowModel
    @Environment(\.openWindow) private var openWindow

    var body: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Picker(Strings.viewModeLabel, selection: $model.viewMode) {
                ForEach(CalendarViewMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
        ToolbarItem(placement: .primaryAction) {
            ControlGroup {
                Button(Strings.previousLabel, systemImage: Symbols.previousMonth.rawValue) { model.step(-1) }
                    .disabled(!model.canStep(-1))
                    .keyboardShortcut(.leftArrow, modifiers: .command)
                Button(Strings.todayLabel) { model.showToday(now: .now) }
                    .help(Strings.showTodayHelp)
                    .keyboardShortcut("t", modifiers: .command)
                Button(Strings.nextLabel, systemImage: Symbols.nextMonth.rawValue) { model.step(1) }
                    .disabled(!model.canStep(1))
                    .keyboardShortcut(.rightArrow, modifiers: .command)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Button(Strings.newEventLabel, systemImage: Symbols.add.rawValue) { model.showsNewEventSheet = true }
                .help(Strings.newEventHelp)
                .keyboardShortcut("n")
                .disabled(model.personalEvents == nil)
        }
        if let paper = model.paper, model.personalEvents != nil {
            ToolbarItem(placement: .primaryAction) {
                PaperPickerButton(paper: paper)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Button(Strings.openFestivalsLabel, systemImage: Symbols.festivals.rawValue) {
                openWindow(id: FestivalsWindow.id)
            }
            .help(Strings.openFestivalsHelp)
        }
        ToolbarItem(placement: .primaryAction) {
            Button(Strings.dayDetailsLabel, systemImage: Symbols.inspector.rawValue) {
                model.showsInspector.toggle()
            }
            .help(Strings.dayDetailsHelp)
        }
    }
}

/// Picks a picture from Photos to read dates off.
private struct PaperPickerButton: View {
    let paper: PaperImportModel
    @State private var item: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            Label(Strings.paperPickLabel, systemImage: Symbols.paper.rawValue)
        }
        .help(Strings.paperPickHelp)
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            item = nil
            Task { await paper.read(try? await picked.loadTransferable(type: PaperPicture.self)) }
        }
    }
}
