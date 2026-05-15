import Foundation
import SwiftData

// §7.5 — single insertion path so the onboarding wizard and AddEnvelopeSheet
// share the same sortOrder logic.
enum EnvelopeRepository {

    @discardableResult
    static func create(
        name: String,
        budgetedAmount: Double,
        colorHex: String,
        icon: String,
        cycle: BudgetCycle = .monthly,
        cycleAnchor: Date? = nil,
        in context: ModelContext
    ) -> Envelope {
        let descriptor = FetchDescriptor<Envelope>(
            sortBy: [SortDescriptor(\.sortOrder, order: .reverse)]
        )
        let lastSort = (try? context.fetch(descriptor).first?.sortOrder) ?? -1
        let envelope = Envelope(
            name: name,
            budgetedAmount: budgetedAmount,
            colorHex: colorHex,
            icon: icon,
            sortOrder: lastSort + 1,
            resetCycle: cycle,
            cycleAnchor: cycleAnchor
        )
        context.insert(envelope)
        return envelope
    }
}
