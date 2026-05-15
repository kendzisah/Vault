import Foundation
import Observation

// §7 — single source of truth for onboarding flow state.
// Persists current step so kill-and-relaunch resumes in place (§9 state machine).
@Observable
@MainActor
final class OnboardingCoordinator {

    enum Step: String, CaseIterable {
        case welcome
        case attribution
        case paywallOrDemo
        case currency
        case income
        case envelopeMethod
        case firstEnvelope
        case faceID
        case notifications
        case coachmarks
        case complete
    }

    private(set) var step: Step
    private weak var settings: AppSettings?
    private var purchaseObserver: NSObjectProtocol?

    init(settings: AppSettings? = nil) {
        self.settings = settings
        if let raw = settings?.onboardingResumeStep, let resumed = Step(rawValue: raw) {
            self.step = resumed
        } else {
            self.step = .welcome
        }

        // §9 — react to purchase no matter where it happens (paywall on launch
        // vs. demo→paywall→buy). PurchaseManager posts `.purchaseCompleted`.
        purchaseObserver = NotificationCenter.default.addObserver(
            forName: .vaultPurchaseCompleted,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.resumePostPurchase() }
        }
    }

    // No deinit needed: NotificationCenter holds the observer until the
    // coordinator (and the app) is torn down, which only happens at process exit.
    // Adding a `deinit` here would conflict with @MainActor isolation.

    func bind(settings: AppSettings) {
        self.settings = settings
        if let raw = settings.onboardingResumeStep, let resumed = Step(rawValue: raw) {
            self.step = resumed
        }
    }

    // MARK: - Transitions

    func advance() {
        switch step {
        case .welcome:        go(to: .attribution)
        case .attribution:    go(to: .currency)
        case .currency:       go(to: .income)
        case .income:         go(to: .envelopeMethod)
        case .envelopeMethod: go(to: .firstEnvelope)
        case .firstEnvelope:  go(to: .faceID)
        case .faceID:         go(to: .notifications)
        case .notifications:
            #if DEBUG
            // Paywall gate is disabled in dev builds; skip straight to coachmarks.
            go(to: .coachmarks)
            #else
            go(to: .paywallOrDemo)
            #endif
        case .paywallOrDemo:  go(to: .coachmarks)      // post-purchase only
        case .coachmarks:     finish()
        case .complete:       break
        }
    }

    func back() {
        guard let prev = previousStep(from: step) else { return }
        go(to: prev)
    }

    func skip() {
        // Skip is identical to advance for steps that allow it; the view decides.
        advance()
    }

    func canGoBack() -> Bool { previousStep(from: step) != nil }

    // MARK: - Branches

    func enterDemo() {
        guard let settings else { return }
        settings.demoModeActive = true
        settings.demoModeStartedAt = Date()
        // Demo path bypasses the rest of onboarding until user buys or exits.
        // We mark onboarding complete so RootView routes to MainTabView; the
        // demo banner handles the exit affordance.
        settings.hasCompletedOnboarding = true
        settings.onboardingResumeStep = nil
    }

    // §5 — user tapped "Maybe later" on the paywall. Stamp the dismissal so
    // the next paywall view becomes a second-chance, then drop them into demo.
    func userDismissedPaywall() {
        guard let settings else { return }
        settings.paywallDismissedAt = Date()
        enterDemo()
    }

    // §5 — user tapped "Stay in demo" on the second-chance. We've now shown
    // them both paywall variants; clear the flag so the regular paywall returns
    // on subsequent visits.
    func dismissSecondChanceToDemo() {
        guard let settings else { return }
        settings.paywallDismissedAt = nil
        enterDemo()
    }

    func exitDemoToPaywall() {
        guard let settings else { return }
        settings.demoModeActive = false
        settings.demoModeStartedAt = nil
        // Reopen onboarding at the paywall step so the user can buy or restart.
        settings.hasCompletedOnboarding = false
        go(to: .paywallOrDemo)
    }

    func resumePostPurchase() {
        guard let settings else { return }
        // Wipe any demo state that may still be around.
        settings.demoModeActive = false
        settings.demoModeStartedAt = nil
        settings.paywallDismissedAt = nil
        // Paywall is the final onboarding gate now — purchasing means setup is
        // already done, so jump straight to coachmarks (which auto-completes).
        if !settings.hasCompletedOnboarding {
            go(to: .coachmarks)
        }
    }

    func goToPaywallStep() { go(to: .paywallOrDemo) }

    // MARK: - Internal

    private func go(to next: Step) {
        step = next
        settings?.onboardingResumeStep = next.rawValue
    }

    private func finish() {
        step = .complete
        settings?.hasCompletedOnboarding = true
        settings?.onboardingResumeStep = nil
        settings?.hasSeenCoachmarks = true
    }

    private func previousStep(from current: Step) -> Step? {
        switch current {
        case .welcome:        return nil
        case .attribution:    return .welcome
        case .currency:       return .attribution
        case .income:         return .currency
        case .envelopeMethod: return .income
        case .firstEnvelope:  return .envelopeMethod
        case .faceID:         return nil   // post-creation, no back
        case .notifications:  return .faceID
        case .paywallOrDemo:  return nil   // setup is already locked in by this point
        case .coachmarks:     return nil
        case .complete:       return nil
        }
    }
}

extension Notification.Name {
    static let vaultPurchaseCompleted = Notification.Name("vault.purchase.completed")
}
