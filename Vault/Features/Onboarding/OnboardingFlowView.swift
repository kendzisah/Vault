import SwiftUI

// §4 — host for the onboarding state machine. Switches on coordinator.step.
struct OnboardingFlowView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase
    @Environment(OnboardingCoordinator.self) private var coordinator

    var body: some View {
        Group {
            switch coordinator.step {
            case .welcome:
                WelcomeCarouselView()
            case .attribution:
                AttributionSurveyView()
            case .paywallOrDemo:
                #if DEBUG
                // Paywall is gated off in dev builds; auto-advance past it.
                Color.clear.onAppear { coordinator.resumePostPurchase() }
                #else
                if settings.paywallDismissedAt != nil {
                    SecondChancePaywallView(onPurchaseComplete: { coordinator.resumePostPurchase() })
                } else {
                    PaywallView(onPurchaseComplete: { coordinator.resumePostPurchase() })
                }
                #endif
            case .currency:
                CurrencyOnboardingStep()
            case .income:
                MonthlyIncomeOnboardingStep()
            case .envelopeMethod:
                EnvelopeMethodExplainerView()
            case .firstEnvelope:
                FirstEnvelopeWizardView()
            case .faceID:
                FaceIDOptInView()
            case .notifications:
                NotificationsOptInView()
            case .coachmarks, .complete:
                // Coachmarks render as an overlay on the dashboard, so we
                // bounce out of onboarding immediately and let MainTabView
                // present them. This also covers the .complete terminal state.
                Color.clear.onAppear { coordinator.advance() }
            }
        }
        .task {
            // §5.2 — capture ASA token early; survives missing AdServices.
            await AttributionService.shared.captureASAToken(into: settings)
        }
        .animation(.easeInOut(duration: 0.18), value: coordinator.step)
    }
}
