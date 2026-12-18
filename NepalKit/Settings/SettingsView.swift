// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct SettingsView: View {
    static let id = "settings"
    private static let minimumSize = CGSize(width: 760, height: 560)

    @Environment(\.scenePhase) private var scenePhase
    let settings: DisplaySettingsModel
    var reminders: RemindersModel?
    var family: FamilyClocksModel?
    let loginItem: LoginItemModel
    let updates: UpdateCheckModel
    let menuBar: MenuBarModel
    let calendarWindow: CalendarWindowModel
    let metadataCache: DeferredAppMetadata
    let dataset: CalendarDataset

    @State private var history = SettingsHistory()
    @State private var search = ""
    @State private var columns = NavigationSplitViewVisibility.all

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            SettingsSidebar(selection: selection, search: $search)
                // The system's sidebar button sits apart; ours joins back and forward.
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: 220, ideal: 230, max: 280)
        } detail: {
            content(for: history.current)
                .formStyle(.grouped)
                .id(history.current)
        }
        .navigationTitle(history.current.title)
        // The sidebar button, then back and forward, lead the title in one group.
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button(Strings.sidebarLabel, systemImage: Symbols.sidebar.rawValue) {
                    withAnimation { columns = columns == .detailOnly ? .all : .detailOnly }
                }
                Button(Strings.backLabel, systemImage: Symbols.previousMonth.rawValue) { history.goBack() }
                    .disabled(!history.canGoBack)
                Button(Strings.forwardLabel, systemImage: Symbols.nextMonth.rawValue) { history.goForward() }
                    .disabled(!history.canGoForward)
            }
        }
        .frame(minWidth: Self.minimumSize.width, minHeight: Self.minimumSize.height)
        // Like the other full windows it makes NepalKit a regular app, so the
        // window comes forward active and stays in ⌘-Tab.
        .onAppear { DockPresence.shared.windowOpened() }
        .onDisappear { DockPresence.shared.windowClosed() }
        .task { loginItem.refreshStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                loginItem.refreshStatus()
            }
        }
    }

    /// The sidebar's selection, kept in the history so back and forward work.
    private var selection: Binding<SettingsTab?> {
        Binding(get: { history.current }, set: { if let page = $0 { history.visit(page) } })
    }

    @ViewBuilder
    private func content(for destination: SettingsTab) -> some View {
        switch destination {
        case .menuBar:
            MenuBarSettingsView(menuBar: menuBar, settings: settings, updateAvailable: updates.isShowingReminder)
        case .general:
            GeneralSettingsView(
                settings: settings,
                loginItem: loginItem,
                dataset: dataset
            )
        case .calendar:
            CalendarSettingsView(calendarWindow: calendarWindow, reminders: reminders)
        case .siri:
            SiriSettingsView()
        case .familyClocks:
            if let family {
                FamilyClocksSettingsView(family: family, reference: settings.timeZone)
            }
        case .updates:
            UpdatesSettingsView(
                updates: updates,
                metadata: metadataCache.value,
                dataset: dataset
            )
        case .privacy:
            PrivacySettingsView(openUpdates: { history.visit(.updates) })
        case .about:
            AboutSettingsView(metadata: metadataCache.value)
        }
    }
}

/// The pages, in groups with space between, each with its coloured tile, and a
/// search that narrows them, as System Settings shows them.
private struct SettingsSidebar: View {
    @Binding var selection: SettingsTab?
    @Binding var search: String
    @FocusState private var focused: Bool

    var body: some View {
        let groups = SettingsTab.groups(matching: search)
        List(selection: $selection) {
            ForEach(groups) { group in
                Section {
                    ForEach(group.tabs) { tab in
                        Label { Text(tab.title) } icon: { SettingsTile(tab: tab) }
                            .tag(tab)
                    }
                }
            }
        }
        // Focus starts in the list, so the open page shows in the accent colour
        // and the arrow keys move between pages.
        .focused($focused)
        .onAppear { focused = true }
        .searchable(text: $search, placement: .sidebar, prompt: Strings.searchSettingsPrompt)
        // The first page a search finds opens, so typing then Return lands on it.
        .onChange(of: search) {
            if let first = groups.first?.tabs.first, !search.isEmpty, !groups.contains(where: { $0.tabs.contains { $0 == selection } }) {
                selection = first
            }
        }
    }
}

/// A page's glyph, white on its colour, in a rounded square.
private struct SettingsTile: View {
    let tab: SettingsTab

    private var color: Color {
        switch tab {
        case .general, .updates, .about: .gray
        case .menuBar, .privacy: .blue
        case .calendar: .red
        case .familyClocks: .green
        case .siri: .indigo
        }
    }

    var body: some View {
        Image(systemName: tab.symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 20, height: 20)
            .background(color, in: .rect(cornerRadius: 5))
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Settings window") {
    SettingsView(
        settings: .preview,
        loginItem: LoginItemModel(service: PreviewLoginService()),
        updates: UpdateCheckModel(service: PreviewUpdateService()),
        menuBar: MenuBarModel(now: AppData.previewInstant, refreshes: false),
        calendarWindow: CalendarWindowModel(grid: MonthGridModel(now: AppData.previewInstant)),
        metadataCache: DeferredAppMetadata(),
        dataset: AppData.dataset
    )
    .frame(width: 700, height: 460)
}
#endif
