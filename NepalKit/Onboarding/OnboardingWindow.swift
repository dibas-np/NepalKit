// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct OnboardingWindow: View {
    static let id = "onboarding"

    @Bindable var model: OnboardingModel
    let today: BikramSambatDate
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Strings.welcomeTitle).font(.largeTitle).bold()
                Text(Strings.welcomeSubtitle).foregroundStyle(.secondary)
            }
            OnboardingStep(number: 1, title: Strings.onboardingDatesQuestion) {
                HStack {
                    ForEach([DigitScript.devanagari, .latin], id: \.self) { digits in
                        Toggle(isOn: Binding(get: { model.digits == digits }, set: { if $0 { model.digits = digits } })) {
                            VStack {
                                Text(model.sample(digits, today: today)).font(.title2).bold()
                                Text(digits == .devanagari ? Strings.onboardingDevanagari : Strings.onboardingLatin).font(.caption)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .toggleStyle(.button)
                    }
                }
            }
            OnboardingStep(number: 2, title: Strings.onboardingCitiesQuestion) {
                FlowCities(model: model)
            }
            OnboardingStep(number: 3, title: Strings.onboardingCalendarQuestion) {
                Text(Strings.calendarEventsInvitation).font(.callout).foregroundStyle(.secondary)
                if model.calendarAccess == .notDetermined {
                    Button(Strings.allowCalendarLabel) { Task { await model.allowCalendar() } }
                } else {
                    Text(model.calendarAccess == .fullAccess ? Strings.calendarAllowed : Strings.calendarAccessDenied)
                        .font(.callout)
                }
            }
            OnboardingStep(number: 4, title: Strings.onboardingRemindersQuestion) {
                Toggle(Strings.onboardingRemindersToggle, isOn: $model.remindsMe)
            }
            HStack {
                Spacer()
                Button(Strings.onboardingDone) {
                    Task {
                        await model.finish()
                        dismissWindow(id: Self.id)
                    }
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            model.showCurrentChoices()
            DockPresence.shared.windowOpened()
        }
        .onDisappear { DockPresence.shared.windowClosed() }
    }
}

private struct OnboardingStep<Content: View>: View {
    let number: Int
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(number) · \(title)")
                .font(.caption)
                .bold()
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            content
        }
    }
}

private struct FlowCities: View {
    let model: OnboardingModel

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], alignment: .leading) {
            ForEach(OnboardingModel.suggestedCities, id: \.self) { identifier in
                Toggle(isOn: Binding(get: { model.isChosen(identifier) }, set: { _ in model.toggle(identifier) })) {
                    Text(OnboardingModel.cityName(identifier))
                        .frame(maxWidth: .infinity)
                }
                .toggleStyle(.button)
                .disabled(model.isInFamily(identifier))
            }
        }
    }
}

#if DEBUG
#Preview("Onboarding") {
    OnboardingWindow(model: OnboardingModel(settings: .preview), today: BikramSambatDate(year: 2083, month: 8, day: 29))
}
#endif
