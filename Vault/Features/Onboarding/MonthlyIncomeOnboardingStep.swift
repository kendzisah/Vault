import SwiftUI
import SwiftData

// §5.5 — captures monthly income for the current BudgetMonth.
// Inline AmountTextField (not a sheet) so it sits under onboarding chrome.
struct MonthlyIncomeOnboardingStep: View {

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator

    @Query private var allMonths: [BudgetMonth]

    @State private var amount: Double = 0

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.incomeTitle,
            subtitle: OnboardingCopy.incomeSubtitle,
            totalSteps: 6,
            currentStep: 1,
            canGoBack: coordinator.canGoBack(),
            onBack: { coordinator.back() },
            primaryTitle: "Continue",
            primaryEnabled: true,
            onPrimary: { saveAndAdvance(skip: false) },
            secondaryTitle: OnboardingCopy.incomeSkipCTA,
            onSecondary: { saveAndAdvance(skip: true) }
        ) {
            VStack(spacing: Theme.Spacing.md) {
                Text(MonthRange.current.displayLabel)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                AmountTextField(
                    amount: $amount,
                    tint: Theme.success,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode)
                )
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear { amount = currentRecord?.monthlyIncome ?? 0 }
    }

    private var currentRecord: BudgetMonth? {
        let key = BudgetMonth.compositeKey(year: MonthRange.current.year, month: MonthRange.current.month)
        return allMonths.first(where: { $0.compositeKey == key })
    }

    private func saveAndAdvance(skip: Bool) {
        let value = skip ? 0 : amount
        if let record = currentRecord {
            record.monthlyIncome = value
        } else {
            let record = BudgetMonth(
                year: MonthRange.current.year,
                month: MonthRange.current.month,
                monthlyIncome: value
            )
            context.insert(record)
        }
        Haptics.success()
        coordinator.advance()
    }
}
