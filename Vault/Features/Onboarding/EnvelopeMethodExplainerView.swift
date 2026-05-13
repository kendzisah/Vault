import SwiftUI

// §5.6 — three-card explainer of envelope methods.
struct EnvelopeMethodExplainerView: View {

    @Environment(OnboardingCoordinator.self) private var coordinator

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.methodTitle,
            totalSteps: 6,
            currentStep: 2,
            canGoBack: coordinator.canGoBack(),
            onBack: { coordinator.back() },
            primaryTitle: OnboardingCopy.methodCTA,
            primaryEnabled: true,
            onPrimary: { coordinator.advance() }
        ) {
            VStack(spacing: Theme.Spacing.md) {
                ForEach(OnboardingCopy.methodCards.indices, id: \.self) { i in
                    let card = OnboardingCopy.methodCards[i]
                    HStack(alignment: .top, spacing: Theme.Spacing.md) {
                        Image(systemName: card.icon)
                            .font(.title2)
                            .foregroundStyle(Theme.primary)
                            .frame(width: 44, height: 44)
                            .background(Theme.primaryLight, in: RoundedRectangle(cornerRadius: Theme.Shape.chipRadius))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.title)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text(card.body)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(Theme.Spacing.md)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
