import SwiftUI

// §5.2 — single-question survey. Selection persists locally; never auto-sent.
struct AttributionSurveyView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator

    @State private var selection: String?

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.attributionTitle,
            subtitle: OnboardingCopy.attributionSubtitle,
            totalSteps: 0,
            currentStep: 0,
            canGoBack: coordinator.canGoBack(),
            onBack: { coordinator.back() },
            onSkip: { coordinator.skip() },
            primaryTitle: "Continue",
            primaryEnabled: true,
            onPrimary: {
                if let selection {
                    settings.attributionSource = selection
                }
                coordinator.advance()
            }
        ) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                ForEach(OnboardingCopy.attributionOptions, id: \.self) { option in
                    Button {
                        Haptics.tap(.light)
                        selection = (selection == option) ? nil : option
                    } label: {
                        HStack {
                            Text(option)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Image(systemName: selection == option ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selection == option ? Theme.primary : Theme.separator)
                        }
                        .padding(Theme.Spacing.md)
                        .background(
                            (selection == option ? Theme.primaryLight : Theme.surface),
                            in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == option ? .isSelected : [])
                }

                Text(OnboardingCopy.attributionFooter)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, Theme.Spacing.sm)
            }
        }
    }
}
