import XCTest
import SwiftData
@testable import Vault

// §18.1 — calendar correctness for spentThisMonth, plus boundary handling.
final class EnvelopeTests: XCTestCase {

    private var container: ModelContainer!

    override func setUpWithError() throws {
        let schema = Schema([Envelope.self, Transaction.self, BudgetMonth.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: config)
    }

    @MainActor
    func test_spentThisMonth_excludesIncomeAndOtherMonths() throws {
        let context = container.mainContext
        let envelope = Envelope(
            name: "Groceries", budgetedAmount: 500,
            colorHex: "#2563EB", icon: "cart.fill", sortOrder: 0
        )
        context.insert(envelope)

        let now = Date()
        let lastMonth = Calendar.current.date(byAdding: .month, value: -1, to: now) ?? now

        context.insert(Transaction(amount: 100, note: "Whole Foods",
                                   date: now, isIncome: false, envelope: envelope))
        context.insert(Transaction(amount: 75, note: "Trader Joes",
                                   date: now, isIncome: false, envelope: envelope))
        context.insert(Transaction(amount: 999, note: "Old purchase",
                                   date: lastMonth, isIncome: false, envelope: envelope))
        context.insert(Transaction(amount: 5000, note: "Salary",
                                   date: now, isIncome: true, envelope: nil))

        XCTAssertEqual(envelope.spentThisMonth, 175, accuracy: 0.001)
        XCTAssertEqual(envelope.remainingThisMonth, 325, accuracy: 0.001)
    }

    func test_status_thresholds() {
        XCTAssertEqual(EnvelopeStatus.from(fraction: 0.0), .onTrack)
        XCTAssertEqual(EnvelopeStatus.from(fraction: 0.84), .onTrack)
        XCTAssertEqual(EnvelopeStatus.from(fraction: 0.85), .nearLimit)
        XCTAssertEqual(EnvelopeStatus.from(fraction: 0.99), .nearLimit)
        XCTAssertEqual(EnvelopeStatus.from(fraction: 1.0), .overspent)
        XCTAssertEqual(EnvelopeStatus.from(fraction: 2.5), .overspent)
    }

    func test_zeroBudget_progressFractionIsZero() {
        let envelope = Envelope(
            name: "Misc", budgetedAmount: 0,
            colorHex: "#16A34A", icon: "questionmark.circle.fill", sortOrder: 0
        )
        let interval = MonthRange.current.interval
        XCTAssertEqual(envelope.progressFraction(in: interval), 0)
        XCTAssertEqual(envelope.status(in: interval), .onTrack)
    }

    func test_monthRange_advanceAcrossYearBoundary() {
        let december = MonthRange(year: 2025, month: 12)
        let january = december.advanced(by: 1)
        XCTAssertEqual(january.year, 2026)
        XCTAssertEqual(january.month, 1)

        let backToDecember = january.advanced(by: -1)
        XCTAssertEqual(backToDecember, december)
    }

    func test_monthRange_leapYearFebruary() {
        let feb2024 = MonthRange(year: 2024, month: 2)
        let interval = feb2024.interval
        let cal = Calendar.current
        let day = cal.date(from: DateComponents(year: 2024, month: 2, day: 29, hour: 12)) ?? Date()
        XCTAssertTrue(interval.contains(day))
    }
}
