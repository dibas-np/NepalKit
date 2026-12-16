// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct SettingsView: View {
    private static let minimumSize = CGSize(width: 640, height: 440)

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

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $tab) {
                ForEach(SettingsTab.allCases) { destination in
                    Tab(destination.title, systemImage: destination.symbol, value: destination) {
                        content(for: destination)
                    }
                }
            }
            .tabViewStyle(.sidebarAdaptable)
            .toolbar(removing: .sidebarToggle)

            SettingsIdentityStrip(metadata: metadataCache.value)
        }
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
        }
    }
}

private struct SettingsIdentityStrip: View {
    let metadata: AppMetadata

    var body: some View {
        HStack(spacing: 8) {
            if let icon = metadata.applicationIcon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .accessibilityHidden(true)
            }
            Text(metadata.name)
                .font(.callout.weight(.semibold))
                .lineLimit(1)
            Text(Strings.versionLabel(metadata.versionDescription))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer(minLength: 12)

            SourceLink(repository: AppMetadata.repositoryURL)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background {
            GlassEffectContainer(spacing: 0) {
                Rectangle()
                    .fill(.clear)
                    .glassEffect(.regular, in: .rect)
            }
        }
        .overlay(alignment: .top) { Divider() }
    }
}

private struct SourceLink: View {
    let repository: URL

    var body: some View {
        Link(destination: repository) {
            HStack(spacing: 4) {
                Image(systemName: Symbols.repository.rawValue)
                    .symbolRenderingMode(.monochrome)
                Text(Strings.sourceLinkTitle)
            }
            .font(.caption)
        }
        .buttonStyle(.glass)
        .lineLimit(1)
        .accessibilityLabel(Strings.repositoryLabel)
        .accessibilityValue(repository.absoluteString)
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
