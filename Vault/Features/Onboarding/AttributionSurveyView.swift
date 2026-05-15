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
                    let isSelected = selection == option
                    Button {
                        Haptics.tap(.light)
                        selection = isSelected ? nil : option
                    } label: {
                        HStack {
                            Text(option)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.3))
                        }
                        .padding(Theme.Spacing.md)
                        .background(
                            Group {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                                        .fill(Theme.Gradient.auroraButton)
                                } else {
                                    RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                }
                            }
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                                .stroke(isSelected ? Color.white.opacity(0.3) : Color.white.opacity(0.12), lineWidth: 0.75)
                        )
                        .shadow(color: isSelected ? Theme.Aurora.violet.opacity(0.4) : .clear, radius: 16, y: 8)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }

                Text(OnboardingCopy.attributionFooter)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, Theme.Spacing.sm)
            }
        }
    }
}
