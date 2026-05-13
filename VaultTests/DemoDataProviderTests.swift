import XCTest
import SwiftData
@testable import Vault

@MainActor
final class DemoDataProviderTests: XCTestCase {

    func test_seed_insertsExpectedEnvelopesAndIncome() throws {
        let container = try DemoDataProvider.makeContainer()
        let context = container.mainContext

        DemoDataProvider.seed(into: context)

        let envelopes = try context.fetch(FetchDescriptor<Envelope>())
        XCTAssertEqual(envelopes.count, DemoDataProvider.envelopeSeeds.count)
        XCTAssertEqual(
            Set(envelopes.map { $0.name }),
            Set(DemoDataProvider.envelopeSeeds.map { $0.name })
        )

        let months = try context.fetch(FetchDescriptor<BudgetMonth>())
        XCTAssertEqual(months.count, 1)
        XCTAssertEqual(months.first?.monthlyIncome, DemoDataProvider.demoIncome)

        let txs = try context.fetch(FetchDescriptor<Transaction>())
        // 25 days × 0–2 randoms — almost always > 0, expect at least 1.
        XCTAssertFalse(txs.isEmpty)
        XCTAssertTrue(txs.allSatisfy { $0.envelope != nil })
    }

    func test_demoContainer_isolatedFromRealStore() throws {
        let demo = try DemoDataProvider.makeContainer()
        let realConfig = ModelConfiguration(isStoredInMemoryOnly: true)
        let real = try ModelContainer(
            for: Envelope.self, Transaction.self, BudgetMonth.self,
            configurations: realConfig
        )

        DemoDataProvider.seed(into: demo.mainContext)

        let realEnvelopes = try real.mainContext.fetch(FetchDescriptor<Envelope>())
        XCTAssertTrue(realEnvelopes.isEmpty, "Demo seeding must not bleed into the real container")
    }
}
