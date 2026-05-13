import XCTest
@testable import Vault

@MainActor
final class OnboardingCoordinatorTests: XCTestCase {

    private var defaults: UserDefaults!
    private var settings: AppSettings!

    override func setUpWithError() throws {
        let suiteName = "vault.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        settings = AppSettings(defaults: defaults)
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: defaults.dictionaryRepresentation().keys.first ?? "")
    }

    func test_freshLaunch_startsAtWelcome() {
        let coord = OnboardingCoordinator(settings: settings)
        XCTAssertEqual(coord.step, .welcome)
    }

    func test_advanceFromWelcomeToAttribution() {
        let coord = OnboardingCoordinator(settings: settings)
        coord.advance()
        XCTAssertEqual(coord.step, .attribution)
        XCTAssertEqual(settings.onboardingResumeStep, "attribution")
    }

    func test_resumesFromPersistedStep() {
        settings.onboardingResumeStep = "income"
        let coord = OnboardingCoordinator(settings: settings)
        XCTAssertEqual(coord.step, .income)
    }

    func test_completeFinishesOnboarding() {
        let coord = OnboardingCoordinator(settings: settings)
        // Walk through every step.
        for _ in OnboardingCoordinator.Step.allCases {
            coord.advance()
        }
        XCTAssertTrue(settings.hasCompletedOnboarding)
        XCTAssertNil(settings.onboardingResumeStep)
    }

    func test_enterDemo_setsDemoStateAndCompletesOnboarding() {
        let coord = OnboardingCoordinator(settings: settings)
        coord.enterDemo()
        XCTAssertTrue(settings.demoModeActive)
        XCTAssertNotNil(settings.demoModeStartedAt)
        XCTAssertTrue(settings.hasCompletedOnboarding)
    }

    func test_exitDemo_reopensOnboardingAtPaywall() {
        let coord = OnboardingCoordinator(settings: settings)
        coord.enterDemo()
        coord.exitDemoToPaywall()
        XCTAssertFalse(settings.demoModeActive)
        XCTAssertFalse(settings.hasCompletedOnboarding)
        XCTAssertEqual(coord.step, .paywallOrDemo)
    }

    func test_resumePostPurchase_advancesToCurrencyStep() {
        let coord = OnboardingCoordinator(settings: settings)
        coord.goToPaywallStep()
        coord.resumePostPurchase()
        XCTAssertEqual(coord.step, .currency)
        XCTAssertFalse(settings.demoModeActive)
    }

    func test_back_doesNotEscapePaywallStep() {
        let coord = OnboardingCoordinator(settings: settings)
        coord.goToPaywallStep()
        // can't go back beyond paywall — except attribution per coordinator rules.
        coord.back()
        XCTAssertEqual(coord.step, .attribution)
    }

    func test_canGoBack_isFalseAtTerminalStartingPoints() {
        let coord = OnboardingCoordinator(settings: settings)
        XCTAssertFalse(coord.canGoBack()) // welcome
        coord.goToPaywallStep()
        coord.resumePostPurchase()
        XCTAssertFalse(coord.canGoBack()) // currency
    }

    func test_userDismissedPaywall_setsTimestampAndEntersDemo() {
        let coord = OnboardingCoordinator(settings: settings)
        coord.goToPaywallStep()
        coord.userDismissedPaywall()
        XCTAssertNotNil(settings.paywallDismissedAt)
        XCTAssertTrue(settings.demoModeActive)
        XCTAssertTrue(settings.hasCompletedOnboarding)
    }

    func test_dismissSecondChance_clearsFlagAndStaysInDemo() {
        let coord = OnboardingCoordinator(settings: settings)
        // Simulate having already done the first dismissal.
        settings.paywallDismissedAt = Date()
        coord.dismissSecondChanceToDemo()
        XCTAssertNil(settings.paywallDismissedAt)
        XCTAssertTrue(settings.demoModeActive)
    }

    func test_resumePostPurchase_clearsPaywallDismissedFlag() {
        let coord = OnboardingCoordinator(settings: settings)
        settings.paywallDismissedAt = Date()
        coord.goToPaywallStep()
        coord.resumePostPurchase()
        XCTAssertNil(settings.paywallDismissedAt)
    }
}
