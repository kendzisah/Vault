import Foundation
import SwiftData

@Model
final class Envelope {
    var id: UUID
    var name: String
    var budgetedAmount: Double
    var colorHex: String
    var icon: String
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Transaction.envelope)
    var transactions: [Transaction] = []

    init(
        id: UUID = UUID(),
        name: String,
        budgetedAmount: Double,
        colorHex: String,
        icon: String,
        sortOrder: Int,
        isArchived: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.budgetedAmount = budgetedAmount
        self.colorHex = colorHex
        self.icon = icon
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}

// §8.1 computed properties. Methods take a DateInterval so the dashboard month
// stepper can drive history views; the *ThisMonth properties are convenience.
extension Envelope {

    func spent(in interval: DateInterval) -> Double {
        transactions
            .filter { !$0.isIncome && interval.contains($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    func remaining(in interval: DateInterval) -> Double {
        budgetedAmount - spent(in: interval)
    }

    // §13.4 — uncapped ratio used to derive status (so ≥1.0 maps to .overspent).
    func rawFraction(in interval: DateInterval) -> Double {
        guard budgetedAmount > 0 else { return 0 }
        return spent(in: interval) / budgetedAmount
    }

    // §8.1 — capped at 1.0 for progress bars and donut share visuals.
    func progressFraction(in interval: DateInterval) -> Double {
        min(rawFraction(in: interval), 1.0)
    }

    func status(in interval: DateInterval) -> EnvelopeStatus {
        EnvelopeStatus.from(fraction: rawFraction(in: interval))
    }

    var spentThisMonth: Double            { spent(in: MonthRange.current.interval) }
    var remainingThisMonth: Double        { remaining(in: MonthRange.current.interval) }
    var progressFraction: Double          { progressFraction(in: MonthRange.current.interval) }
    var statusThisMonth: EnvelopeStatus   { status(in: MonthRange.current.interval) }
}
