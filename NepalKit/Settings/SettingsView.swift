// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct SettingsView: View {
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

    @State private var tab: SettingsTab? = SettingsTab.landingTab
    @State private var search = ""

    var body: some View {
        NavigationSplitView {
            SettingsSidebar(selection: $tab, search: $search)
                // Without the sidebar button the window keeps one row of title bar, not two.
                .toolbar(removing: .sidebarToggle)
        } detail: {
            if let tab {
                SettingsPage(title: tab.title) { content(for: tab) }
                    .id(tab)
            }
        }
        .navigationTitle(Strings.settingsWindowTitle)
        .frame(minWidth: Self.minimumSize.width, minHeight: Self.minimumSize.height)
        .task { loginItem.refreshStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                loginItem.refreshStatus()
            }
        }
    }

    @ViewBuilder
    private func content(for destination: SettingsTab) -> some View {
        switch destination {
        case .menuBar:
            MenuBarSettingsView(
                menuBar: menuBar,
                settings: settings,
                reminders: reminders,
                updateAvailable: updates.isShowingReminder
            )
        case .general:
            GeneralSettingsView(
                settings: settings,
                loginItem: loginItem,
                dataset: dataset
            )
        case .calendar:
            CalendarSettingsView(calendarWindow: calendarWindow)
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
            PrivacySettingsView()
        case .about:
            AboutSettingsView(metadata: metadataCache.value)
        }
    }
}

/// The pages under their headings, with a search that narrows them.
private struct SettingsSidebar: View {
    @Binding var selection: SettingsTab?
    @Binding var search: String

    var body: some View {
        let groups = SettingsTab.groups(matching: search)
        List(selection: $selection) {
            ForEach(groups) { group in
                Section(group.title) {
                    ForEach(group.tabs) { tab in
                        Label(tab.title, systemImage: tab.symbol).tag(tab)
                    }
                }
            }
        }
        .searchable(text: $search, placement: .sidebar, prompt: Strings.searchSettingsPrompt)
        // The first page a search finds opens, so typing then Return lands on it.
        .onChange(of: search) {
            if let first = groups.first?.tabs.first, !search.isEmpty, !groups.contains(where: { $0.tabs.contains { $0 == selection } }) {
                selection = first
            }
        }
        .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 260)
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
