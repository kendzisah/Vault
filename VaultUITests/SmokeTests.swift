import XCTest

// Placeholder UI test target so the scheme compiles. Real flows land in
// Phase E (AddTransactionSpeedTests) and Phase G (OnboardingFlowTests).
final class SmokeTests: XCTestCase {
    func test_appLaunches() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.exists)
    }
}
