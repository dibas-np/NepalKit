// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// The greeting card itself, drawn flat so it renders as an image.
struct GreetingCardView: View {
    let card: GreetingCard
    let settings: DisplaySettings

    var body: some View {
        let onColour = card.style.background != nil
        VStack(alignment: .leading, spacing: 12) {
            Text(card.greeting(style: settings.monthNames))
                .font(.largeTitle)
                .bold()
                .fixedSize(horizontal: false, vertical: true)
            Text(card.signature(settings: settings))
                .font(.headline)
            Text(Strings.appName)
                .font(.caption)
                .opacity(0.7)
        }
        .foregroundStyle(onColour ? Color.white : Color.primary)
        .padding(28)
        .frame(width: 420, alignment: .leading)
        .background(card.style.background ?? Color(nsColor: .windowBackgroundColor))
    }

    func image(scale: CGFloat = 2) -> Image? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = scale
        return renderer.nsImage.map { Image(nsImage: $0) }
    }
}

/// The festival detail's greeting card section: the card, who it's from, its style, and Share.
struct GreetingCardSection: View {
    let item: FestivalItem
    let settings: DisplaySettings
    @AppStorage(SettingsStore.greetingFromKey, store: SettingsStore.sharedDefaults) private var from = ""
    @State private var style: GreetingCard.Style = .classic

    var body: some View {
        let card = GreetingCard(item: item, from: from, style: style)
        let view = GreetingCardView(card: card, settings: settings)
        Section(Strings.greetingCardSection) {
            view
                .clipShape(.rect(cornerRadius: 12))
                .accessibilityElement(children: .combine)
            TextField(Strings.greetingFromLabel, text: $from)
            Picker(Strings.greetingStyleLabel, selection: $style) {
                ForEach(GreetingCard.Style.allCases) { Text($0.title).tag($0) }
            }
            if let image = view.image() {
                ShareLink(item: image, preview: SharePreview(card.greeting(style: settings.monthNames), image: image)) {
                    Label(Strings.shareGreetingLabel, systemImage: Symbols.share.rawValue)
                }
            }
        }
    }
}
