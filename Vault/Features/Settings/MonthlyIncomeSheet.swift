import SwiftUI
import SwiftData

// §12.7 Budget section — set the current month's expected income.
struct MonthlyIncomeSheet: View {

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings

    @Query private var allMonths: [BudgetMonth]
    @State private var amount: Double = 0
    @State private var loaded = false

    var onCompletion: (() -> Void)? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.lg) {
                Text(MonthRange.current.displayLabel)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                AmountTextField(
                    amount: $amount,
                    tint: Theme.success,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode)
                )
                .padding(.horizontal, Theme.Spacing.md)
                Spacer(minLength: 0)
            }
            .padding(.top, Theme.Spacing.lg)
            .navigationTitle("Monthly income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).fontWeight(.semibold)
                }
            }
            .onAppear { if !loaded { load() } }
        }
        .presentationDetents([.medium])
    }

    private var currentMonthRecord: BudgetMonth? {
        let key = BudgetMonth.compositeKey(year: MonthRange.current.year, month: MonthRange.current.month)
        return allMonths.first(where: { $0.compositeKey == key })
    }

    private func load() {
        amount = currentMonthRecord?.monthlyIncome ?? 0
        loaded = true
    }

    private func save() {
        if let record = currentMonthRecord {
            record.monthlyIncome = amount
        } else {
            let record = BudgetMonth(
                year: MonthRange.current.year,
                month: MonthRange.current.month,
                monthlyIncome: amount
            )
            context.insert(record)
        }
        Haptics.success()
        if let onCompletion {
            onCompletion()
        } else {
            dismiss()
        }
    }
}
