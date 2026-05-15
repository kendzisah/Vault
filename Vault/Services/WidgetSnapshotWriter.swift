import Foundation
import SwiftData
import WidgetKit

// §11.2 — writes the App Group snapshot the widget reads. Called from
// AddTransactionSheet and any code path that mutates envelope/transaction state.
@MainActor
enum WidgetSnapshotWriter {

    static func write(context: ModelContext, settings: AppSettings) {
        guard let defaults = UserDefaults(suiteName: SnapshotPayload.appGroup) else { return }
        let monthInterval = MonthRange.current.interval

        let envelopeFetch = FetchDescriptor<Envelope>(
            predicate: #Predicate { !$0.isArchived },
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        let envelopes = (try? context.fetch(envelopeFetch)) ?? []

        // Monthly-equivalent budget so mixed-cycle envelopes compare apples-to-apples.
        let totalBudgeted = envelopes.reduce(0) { $0 + $1.monthlyBudgetEquivalent }
        // Spend rolls up across the calendar month for the widget's at-a-glance feel.
        let totalSpent = envelopes.reduce(0) { $0 + $1.spent(in: monthInterval) }
        let totalLeft = totalBudgeted - totalSpent
        let fraction = totalBudgeted > 0 ? min(totalSpent / totalBudgeted, 1.0) : 0

        // Top 3 by spend within each envelope's current cycle, so weekly/biweekly
        // envelopes report "this period" rather than "this calendar month."
        struct Spend {
            let envelope: Envelope
            let spent: Double
        }
        let pairs: [Spend] = envelopes.map {
            Spend(envelope: $0, spent: $0.spent(in: $0.currentCycleInterval()))
        }
        let topPairs = pairs.sorted { $0.spent > $1.spent }.prefix(3)
        let top: [SnapshotPayload.TopEnvelope] = topPairs.map { pair in
            let env = pair.envelope
            let envFraction = env.budgetedAmount > 0
                ? min(pair.spent / env.budgetedAmount, 1.0)
                : 0
            return SnapshotPayload.TopEnvelope(
                name: env.name,
                colorHex: env.colorHex,
                left: env.budgetedAmount - pair.spent,
                fraction: envFraction
            )
        }

        let nextVersion = settings.widgetSnapshotVersion + 1
        let payload = SnapshotPayload(
            totalBudgeted: totalBudgeted,
            totalSpent: totalSpent,
            totalLeft: totalLeft,
            fraction: fraction,
            topEnvelopes: top,
            monthLabel: MonthRange.current.monthLabel,
            snapshotVersion: nextVersion
        )
        payload.write(to: defaults)
        settings.widgetSnapshotVersion = nextVersion
        WidgetCenter.shared.reloadAllTimelines()
    }
}
