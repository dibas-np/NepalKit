// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore
import os

/// Keeps today's date on NepalKit's Dock icon while the app isn't running, for
/// people who keep NepalKit in the Dock. The Dock loads this bundle from the
/// app's PlugIns folder, named by NSDockTilePlugIn in the app's Info.plist.
/// It follows Nepal Time: the Dock can't read the app's settings.
@objc(NepalKitDockTilePlugIn)
final class DockTilePlugIn: NSObject, NSDockTilePlugIn {
    private static let log = Logger(subsystem: "com.dibas.NepalKit.NepalKit.DockTile", category: "DockTile")

    /// The app around this plug-in (NepalKit.app/Contents/PlugIns/…), whose asset catalog has the artwork.
    private let app = Bundle(url: Bundle(for: DockTilePlugIn.self).bundleURL
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent())
    private var dockTile: NSDockTile?
    private var updates: [Task<Void, Never>] = []

    func setDockTile(_ dockTile: NSDockTile?) {
        updates.forEach { $0.cancel() }
        updates = []
        self.dockTile = dockTile
        guard dockTile != nil else { return }
        Self.log.info("Dating the Dock tile from \(self.app?.bundlePath ?? "no app", privacy: .public)")
        updates = [
            Task { [weak self] in await self?.keepDated() },
            Task { [weak self] in
                for await _ in NSWorkspace.shared.notificationCenter.notifications(named: NSWorkspace.didWakeNotification) { self?.draw() }
            },
            Task { [weak self] in
                for await _ in NotificationCenter.default.notifications(named: .NSSystemClockDidChange) { self?.draw() }
            },
        ]
    }

    /// Draws today, then again after each Nepal midnight.
    private func keepDated() async {
        while !Task.isCancelled {
            draw()
            guard let midnight = TimeZone.nepal.nextMidnight(after: .now) else { return }
            try? await Task.sleep(for: .seconds(midnight.timeIntervalSinceNow + 1))
        }
    }

    private func draw() {
        guard let dockTile, let app, let face = DockTile.face(now: .now, timeZone: .nepal, in: .v2) else { return }
        dockTile.contentView = NSImageView(image: DockTile.image(month: face.month, day: face.day, artwork: app))
        dockTile.display()
    }
}
