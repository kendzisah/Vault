import XCTest
@testable import Vault

// §18.1 — currency formatter coverage for unusual decimal counts.
final class CurrencyFormatterTests: XCTestCase {

    func test_usd_twoDecimals() {
        XCTAssertEqual(CurrencyFormatter.decimalDigits(for: "USD"), 2)
        let s = CurrencyFormatter.format(12.5, code: "USD")
        XCTAssertTrue(s.contains("12.50") || s.contains("12,50"),
                     "Expected USD to format with two decimals, got \(s)")
    }

    func test_jpy_zeroDecimals() {
        XCTAssertEqual(CurrencyFormatter.decimalDigits(for: "JPY"), 0)
        let s = CurrencyFormatter.format(1234, code: "JPY")
        // Decimal point must not appear; thousands separators are allowed.
        XCTAssertFalse(s.contains("."), "JPY must not contain a decimal point: \(s)")
    }

    func test_kwd_threeDecimals() {
        XCTAssertEqual(CurrencyFormatter.decimalDigits(for: "KWD"), 3)
        let s = CurrencyFormatter.format(1.5, code: "KWD")
        let hasThree = s.contains("1.500") || s.contains("1,500")
        XCTAssertTrue(hasThree, "Expected KWD to format with three decimals, got \(s)")
    }

    func test_eur_twoDecimals() {
        XCTAssertEqual(CurrencyFormatter.decimalDigits(for: "EUR"), 2)
    }

    func test_signedFormatting() {
        let pos = CurrencyFormatter.format(signed: 10.0, code: "USD", isIncome: true)
        XCTAssertTrue(pos.hasPrefix("+"))
        let neg = CurrencyFormatter.format(signed: -10.0, code: "USD")
        XCTAssertTrue(neg.hasPrefix("-"))
    }
}

