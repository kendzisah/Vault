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

    // §A — reset cadence + rolling-period anchor. Defaulting both lets SwiftData
    // do a lightweight migration: older rows pick up `monthly` / nil on read.
    var resetCycle: String = BudgetCycle.monthly.rawValue
    var cycleAnchor: Date? = nil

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
        createdAt: Date = .now,
        resetCycle: BudgetCycle = .monthly,
        cycleAnchor: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.budgetedAmount = budgetedAmount
        self.colorHex = colorHex
        self.icon = icon
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.resetCycle = resetCycle.rawValue
        self.cycleAnchor = cycleAnchor
    }
}

// §8.1 computed properties. Methods take a DateInterval so the dashboard month
// stepper can drive history views; the *ThisMonth / *ThisCycle properties are convenience.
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

// §A — cycle-aware helpers. Use these everywhere the user-facing intent is
// "this envelope's current period," not "this calendar month."
extension Envelope {
    var cycle: BudgetCycle {
        BudgetCycle(rawValue: resetCycle) ?? .monthly
    }

    // Interval covering the envelope's current period at the reference date.
    // Monthly: the calendar month containing `reference`.
    // Weekly / Biweekly: rolling 7- or 14-day window anchored at `cycleAnchor`
    // (falling back to the envelope's createdAt) — so the user's first period
    // starts the day they created the envelope, and cycles thereafter.
    func currentCycleInterval(reference: Date = .now) -> DateInterval {
        switch cycle {
        case .monthly:
            return Calendar.current.dateInterval(of: .month, for: reference)
                ?? DateInterval(start: reference, duration: 0)
        case .weekly:
            return rollingInterval(periodDays: 7, reference: reference)
        case .biweekly:
            return rollingInterval(periodDays: 14, reference: reference)
        }
    }

    private func rollingInterval(periodDays: Int, reference: Date) -> DateInterval {
        let cal = Calendar.current
        let anchor = cal.startOfDay(for: cycleAnchor ?? createdAt)
        let periodSeconds: TimeInterval = TimeInterval(periodDays) * 86_400
        let elapsed = reference.timeIntervalSince(anchor)
        let periodsSince = floor(elapsed / periodSeconds)
        let start = anchor.addingTimeInterval(periodsSince * periodSeconds)
        return DateInterval(start: start, duration: periodSeconds)
    }

    // Budget normalized to a comparable monthly figure for mixed-cycle totals.
    var monthlyBudgetEquivalent: Double {
        budgetedAmount * cycle.perMonth
    }

    var spentThisCycle: Double            { spent(in: currentCycleInterval()) }
    var remainingThisCycle: Double        { remaining(in: currentCycleInterval()) }
    var progressFractionThisCycle: Double { progressFraction(in: currentCycleInterval()) }
    var statusThisCycle: EnvelopeStatus   { status(in: currentCycleInterval()) }
}
