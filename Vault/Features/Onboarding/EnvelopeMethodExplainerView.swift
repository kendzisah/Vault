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
                let tints: [Color] = [Theme.Aurora.blue, Theme.Aurora.emerald, Theme.Aurora.magenta]
                ForEach(OnboardingCopy.methodCards.indices, id: \.self) { i in
                    let card = OnboardingCopy.methodCards[i]
                    let tint = tints[i % tints.count]
                    HStack(alignment: .top, spacing: Theme.Spacing.md) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [tint.opacity(0.4), tint.opacity(0.16)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 46, height: 46)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Color.white.opacity(0.18), lineWidth: 0.6)
                                )
                            Image(systemName: card.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(.white)
                                .shadow(color: tint.opacity(0.6), radius: 5)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.title)
                                .font(.system(.headline, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                            Text(card.body)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .glassCard()
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
