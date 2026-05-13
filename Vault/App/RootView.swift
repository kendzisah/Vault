import SwiftUI

// §7 root — onboarding gate, then paywall/demo gate, then app-lock-wrapped main tabs.
struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if !settings.hasCompletedOnboarding {
                OnboardingFlowView()
                    .transition(.opacity)
            } else if !settings.isPurchased && !settings.demoModeActive {
                // Post-onboarding paywall (e.g. lapsed subscription). The
                // "Maybe later — try demo" affordance is hidden here; the
                // user already chose their lane during onboarding.
                if settings.paywallDismissedAt != nil {
                    SecondChancePaywallView()
                        .transition(.opacity)
                } else {
                    PaywallView(allowDismissToDemo: false)
                        .transition(.opacity)
                }
            } else {
                AppLockGate { MainTabView() }
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: settings.hasCompletedOnboarding)
        .animation(.easeInOut(duration: 0.18), value: settings.isPurchased)
        .animation(.easeInOut(duration: 0.18), value: settings.demoModeActive)
    }
}
