import Foundation
import SwiftData

@Model
final class BudgetMonth {
    @Attribute(.unique) var compositeKey: String
    var year: Int
    var month: Int
    var monthlyIncome: Double
    var createdAt: Date

    init(year: Int, month: Int, monthlyIncome: Double = 0, createdAt: Date = .now) {
        self.year = year
        self.month = month
        self.compositeKey = BudgetMonth.compositeKey(year: year, month: month)
        self.monthlyIncome = monthlyIncome
        self.createdAt = createdAt
    }

    static func compositeKey(year: Int, month: Int) -> String {
        String(format: "%04d-%02d", year, month)
    }
}

extension BudgetMonth {
    var range: MonthRange { MonthRange(year: year, month: month) }
}
