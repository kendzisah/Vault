import Foundation

// §6.5 — single source of truth for currency formatting. Cached per code so
// every label re-render doesn't allocate. JPY shows 0 decimals; KWD shows 3.
enum CurrencyFormatter {

    private static var cache: [String: NumberFormatter] = [:]
    private static let lock = NSLock()

    static func format(_ amount: Double, code: String) -> String {
        let formatter = formatter(for: code)
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }

    static func format(signed amount: Double, code: String, isIncome: Bool = false) -> String {
        let display = abs(amount)
        let body = format(display, code: code)
        if isIncome { return "+" + body }
        if amount < 0 { return "-" + body }
        return body
    }

    static func decimalDigits(for code: String) -> Int {
        formatter(for: code).maximumFractionDigits
    }

    private static func formatter(for code: String) -> NumberFormatter {
        lock.lock()
        defer { lock.unlock() }
        if let cached = cache[code] { return cached }
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = code
        f.locale = Locale.current
        cache[code] = f
        return f
    }
}
