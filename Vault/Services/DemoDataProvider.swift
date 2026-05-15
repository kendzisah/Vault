import Foundation
import SwiftData

// §5.11 — seeds an in-memory ModelContainer with realistic sample data so a
// prospective buyer can experience the product without paying.
enum DemoDataProvider {

    struct EnvelopeSeed {
        let name: String
        let budget: Double
        let icon: String
        let color: String
        let cycle: BudgetCycle
    }

    static let envelopeSeeds: [EnvelopeSeed] = [
        EnvelopeSeed(name: "Groceries",     budget: 150,  icon: "cart.fill",           color: Theme.envelopeColorHexes[0], cycle: .weekly),
        EnvelopeSeed(name: "Rent",          budget: 1800, icon: "house.fill",          color: Theme.envelopeColorHexes[1], cycle: .monthly),
        EnvelopeSeed(name: "Gas",           budget: 75,   icon: "fuelpump.fill",       color: Theme.envelopeColorHexes[3], cycle: .biweekly),
        EnvelopeSeed(name: "Dining",        budget: 300,  icon: "fork.knife",          color: Theme.envelopeColorHexes[7], cycle: .monthly),
        EnvelopeSeed(name: "Fun Money",     budget: 50,   icon: "gamecontroller.fill", color: Theme.envelopeColorHexes[2], cycle: .weekly),
        EnvelopeSeed(name: "Subscriptions", budget: 50,   icon: "creditcard.fill",     color: Theme.envelopeColorHexes[4], cycle: .monthly)
    ]

    static let demoIncome: Double = 4500

    static func makeContainer() throws -> ModelContainer {
        let schema = Schema([Envelope.self, Transaction.self, BudgetMonth.self])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: config)
    }

    static func seed(into context: ModelContext) {
        var envelopes: [Envelope] = []
        for (i, seed) in envelopeSeeds.enumerated() {
            let env = Envelope(
                name: seed.name,
                budgetedAmount: seed.budget,
                colorHex: seed.color,
                icon: seed.icon,
                sortOrder: i,
                resetCycle: seed.cycle
            )
            context.insert(env)
            envelopes.append(env)
        }

        let now = Date()
        let calendar = Calendar.current

        var generator = SystemRandomNumberGenerator()
        for dayOffset in 0..<25 {
            // Roughly 1.2 transactions per day on average.
            let count = Int.random(in: 0...2, using: &generator)
            for _ in 0..<count {
                guard let date = calendar.date(byAdding: .day, value: -dayOffset, to: now) else { continue }
                let envelope = envelopes.randomElement(using: &generator)!
                let amount = Double.random(in: 4...90, using: &generator).rounded() // whole dollars
                let note = noteFor(envelope: envelope, generator: &generator)
                let tx = Transaction(
                    amount: amount,
                    note: note,
                    date: date,
                    isIncome: false,
                    envelope: envelope
                )
                context.insert(tx)
            }
        }

        let month = MonthRange.current
        let budget = BudgetMonth(year: month.year, month: month.month, monthlyIncome: demoIncome)
        context.insert(budget)
    }

    private static let notesByEnvelope: [String: [String]] = [
        "Groceries":     ["Trader Joe's", "Whole Foods", "Local market", "Costco run"],
        "Rent":          ["Rent"],
        "Gas":           ["Shell", "Chevron", "BP"],
        "Dining":        ["Lunch", "Coffee", "Dinner out", "Takeout"],
        "Fun Money":     ["Movie", "Concert", "Books", "Hobby supplies"],
        "Subscriptions": ["Streaming", "Cloud storage"]
    ]

    private static func noteFor(envelope: Envelope, generator: inout some RandomNumberGenerator) -> String {
        let bank = notesByEnvelope[envelope.name] ?? ["Misc"]
        return bank.randomElement(using: &generator) ?? "Misc"
    }
}
