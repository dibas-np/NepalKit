// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// A picture to share, so its sizes and colours are its own, not the window's.
struct GreetingCardView: View {
    let card: GreetingCard
    let settings: DisplaySettings

    var body: some View {
        Group {
            switch card.style {
            case .illustrated: IllustratedCard(card: card, settings: settings)
            case .boldType: BoldTypeCard(card: card, settings: settings)
            }
        }
        .frame(width: card.size.points.width, height: card.size.points.height)
        .environment(\.colorScheme, .light)
    }

    func image(scale: CGFloat = 3) -> Image? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = scale
        return renderer.nsImage.map { Image(nsImage: $0) }
    }
}

private struct IllustratedCard: View {
    let card: GreetingCard
    let settings: DisplaySettings

    var body: some View {
        VStack(spacing: 0) {
            GreetingArt(occasion: card.occasion, date: card.item.date)
                .frame(height: card.size.artHeight)
            VStack(alignment: .leading, spacing: 6) {
                Text(card.englishGreeting)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(card.occasion.accent)
                Text(card.nepaliGreeting)
                    .font(.system(size: 28, weight: .bold))
                    .minimumScaleFactor(0.5)
                Spacer(minLength: 0)
                Divider()
                HStack {
                    if let sender = card.sender { Text(Strings.greetingFrom(sender)).fontWeight(.semibold) }
                    Spacer()
                    Text(card.dates(settings: settings)).foregroundStyle(.secondary).layoutPriority(1)
                }
                .font(.system(size: 12))
                .lineLimit(1)
                .padding(.top, 4)
            }
            .padding(EdgeInsets(top: 22, leading: 24, bottom: 18, trailing: 24))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .foregroundStyle(.black)
            .background(.white)
        }
    }
}

private struct BoldTypeCard: View {
    let card: GreetingCard
    let settings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading) {
            Text(card.englishGreeting).font(.system(size: 14, weight: .semibold))
            Spacer()
            Text(card.nepaliGreeting)
                .font(.system(size: 44, weight: .bold))
                .minimumScaleFactor(0.5)
            Spacer()
            Text([card.sender.map(Strings.greetingFrom), card.dates(settings: settings)].compactMap(\.self).joined(separator: " · "))
                .font(.system(size: 13))
        }
        .foregroundStyle(.white)
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(card.occasion.accent)
    }
}

struct GreetingCardSection: View {
    let item: FestivalItem
    let settings: DisplaySettings
    @AppStorage(SettingsStore.greetingFromKey, store: SettingsStore.sharedDefaults) private var from = ""
    @State private var style: GreetingCard.Style = .illustrated
    @State private var size: GreetingCard.Size = .card

    private static let previewHeight: CGFloat = 320

    var body: some View {
        let card = GreetingCard(item: item, from: from, style: style, size: size)
        let view = GreetingCardView(card: card, settings: settings)
        let scale = Self.previewHeight / size.points.height
        Section(Strings.greetingCardSection) {
            view
                .scaleEffect(scale)
                .frame(width: size.points.width * scale, height: Self.previewHeight)
                .clipShape(.rect(cornerRadius: 12))
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            Picker(Strings.greetingStyleLabel, selection: $style) {
                ForEach(GreetingCard.Style.allCases) { Text($0.title).tag($0) }
            }
            Picker(Strings.greetingSizeLabel, selection: $size) {
                ForEach(GreetingCard.Size.allCases) { Text($0.title).tag($0) }
            }
            LabeledContent(Strings.greetingFromLabel) {
                FormTextField(label: Strings.greetingFromLabel, text: $from)
            }
            if let image = view.image() {
                ShareLink(item: image, preview: SharePreview(card.englishGreeting, image: image)) {
                    Label(Strings.shareGreetingLabel, systemImage: Symbols.share.rawValue)
                }
            }
        }
    }
}
