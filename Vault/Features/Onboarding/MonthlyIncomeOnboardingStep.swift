import SwiftUI
import SwiftData

// §5.5 — captures monthly income for the current BudgetMonth.
// Inline AmountField (not a sheet) so it sits under onboarding chrome.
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
                AmountField(
                    amount: $amount,
                    tint: Theme.success,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode),
                    currencyCode: settings.currencyCode
                )
                exampleNote
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear { amount = currentRecord?.monthlyIncome ?? 0 }
    }

    // Tiny example so the "baseline + extras" mental model lands before users
    // hit the dashboard for the first time.
    private var exampleNote: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .font(.caption2)
                    .foregroundStyle(Theme.Aurora.emerald)
                Text("How this works")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.textSecondary)
            }
            Text("Your salary is the baseline. Any one-off income you log later (freelance, refunds, bonuses) gets added on top — so a $3,500 salary plus a $200 side gig shows as $3,700 for the month.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                )
        )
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
