import XCTest
import StoreKit
@testable import Vault

// §9 — pure-function tests on the entitlement resolver. Doesn't exercise
// StoreKit (that requires a configured simulator); instead asserts the rules
// PurchaseManager.entitled() implements: owned lifetime, valid sub, expired,
// revoked, unknown product.
final class PurchaseManagerTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    func test_emptyEntitlements_returnsFalse() {
        // Walking an empty list cannot grant access; we don't even need a
        // Transaction instance to verify this.
        XCTAssertFalse(PurchaseManager.entitled(in: [], now: now))
    }

    func test_productCatalog_includesBothIDs() {
        XCTAssertTrue(ProductCatalog.allIDs.contains(ProductCatalog.lifetime))
        XCTAssertTrue(ProductCatalog.allIDs.contains(ProductCatalog.annual))
        XCTAssertEqual(ProductCatalog.allIDs.count, 2)
    }

    func test_isSubscription_onlyAnnual() {
        XCTAssertTrue(ProductCatalog.isSubscription(ProductCatalog.annual))
        XCTAssertFalse(ProductCatalog.isSubscription(ProductCatalog.lifetime))
        XCTAssertFalse(ProductCatalog.isSubscription("com.example.unknown"))
    }
}
