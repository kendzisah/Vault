import SwiftUI

// §7 root — onboarding gate, then paywall/demo gate, then app-lock-wrapped main tabs.
// AuroraBackdrop lives at the root so every gate state shares the same
// northern-lights backdrop without each screen having to provide its own.
struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        ZStack {
            AuroraBackdrop().ignoresSafeArea()
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        Group {
            if !settings.hasCompletedOnboarding {
                OnboardingFlowView()
                    .transition(.opacity)
            } else if !paywallGateSatisfied {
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

    private var paywallGateSatisfied: Bool {
        #if DEBUG
        // Paywall is disabled in dev builds so the app can be tested end-to-end
        // without going through StoreKit. TestFlight/Release builds (which lack
        // the DEBUG flag) restore the normal gate.
        return true
        #else
        return settings.isPurchased || settings.demoModeActive
        #endif
    }
}
