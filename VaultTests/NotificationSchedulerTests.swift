import XCTest
@testable import Vault

final class NotificationSchedulerTests: XCTestCase {

    func test_crossesLowBalance_returnsFalseForZeroBudget() {
        XCTAssertFalse(NotificationScheduler.crossesLowBalance(remaining: 5, budget: 0, threshold: 0.2))
    }

    func test_crossesLowBalance_returnsTrueWhenBelowThreshold() {
        // 15/100 = 0.15 < 0.2
        XCTAssertTrue(NotificationScheduler.crossesLowBalance(remaining: 15, budget: 100, threshold: 0.2))
    }

    func test_crossesLowBalance_returnsFalseAtOrAboveThreshold() {
        // 20/100 = 0.20, not strictly less than 0.2
        XCTAssertFalse(NotificationScheduler.crossesLowBalance(remaining: 20, budget: 100, threshold: 0.2))
        XCTAssertFalse(NotificationScheduler.crossesLowBalance(remaining: 50, budget: 100, threshold: 0.2))
    }

    func test_crossesLowBalance_handlesNegativeRemaining() {
        // overspent — definitely below threshold
        XCTAssertTrue(NotificationScheduler.crossesLowBalance(remaining: -5, budget: 100, threshold: 0.2))
    }
}
