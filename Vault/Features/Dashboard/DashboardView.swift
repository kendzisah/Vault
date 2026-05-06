import SwiftUI
import SwiftData

// §12.2 — single-glance "where am I this month?".
struct DashboardView: View {

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings

    @Query(filter: #Predicate<Envelope> { !$0.isArchived },
           sort: [SortDescriptor(\Envelope.sortOrder)])
    private var envelopes: [Envelope]

    @Query(sort: [SortDescriptor(\BudgetMonth.year, order: .reverse),
                  SortDescriptor(\BudgetMonth.month, order: .reverse)])
    private var budgetMonths: [BudgetMonth]

    @Query(sort: [SortDescriptor(\Transaction.date, order: .reverse)])
    private var allTransactions: [Transaction]

    @State private var visibleMonth: MonthRange = .current
    @State private var addingTransaction = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        if envelopes.isEmpty {
                            emptyState
                                .padding(.top, Theme.Spacing.xxl)
                        } else {
                            header
                            SummaryCard(
                                budgeted: totalBudgeted,
                                spent: totalSpent,
                                income: monthIncome,
                                currencyCode: settings.currencyCode
                            )
                            DonutChartView(slices: donutSlices)
                            envelopeRows
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.bottom, Theme.Spacing.xxl)
                }
                if !envelopes.isEmpty {
                    fab
                        .padding(.trailing, Theme.Spacing.md)
                        .padding(.bottom, Theme.Spacing.md)
                }
            }
            .background(Theme.background)
            .navigationTitle(visibleMonth.isCurrent ? "This month" : visibleMonth.displayLabel)
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $addingTransaction) {
                AddTransactionSheet(prefilledEnvelope: nil)
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            Text("Overview")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.6)
            Spacer()
            monthStepper
        }
    }

    private var monthStepper: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Button {
                visibleMonth = visibleMonth.advanced(by: -1)
                Haptics.tap(.light)
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("Previous month")

            Text(visibleMonth.displayLabel)
                .font(.subheadline.weight(.medium))
                .frame(minWidth: 110)

            Button {
                visibleMonth = visibleMonth.advanced(by: 1)
                Haptics.tap(.light)
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("Next month")
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, 4)
        .background(Theme.surface, in: Capsule())
    }

    private var envelopeRows: some View {
        VStack(spacing: 0) {
            ForEach(envelopes) { envelope in
                NavigationLink(value: envelope) {
                    EnvelopeRowView(envelope: envelope, interval: visibleMonth.interval, currencyCode: settings.currencyCode)
                        .padding(Theme.Spacing.md)
                }
                .buttonStyle(.plain)
                if envelope.id != envelopes.last?.id {
                    Divider().padding(.leading, Theme.Spacing.lg + 40)
                }
            }
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
        .navigationDestination(for: Envelope.self) { envelope in
            EnvelopeDetailView(envelope: envelope)
        }
    }

    private var fab: some View {
        Button {
            addingTransaction = true
            Haptics.tap(.medium)
        } label: {
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Theme.primary, in: Circle())
                .shadow(color: Theme.primary.opacity(0.4), radius: 8, y: 4)
        }
        .accessibilityLabel("Add transaction")
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: "tray")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.textSecondary)
            Text("Set up your first envelope")
                .font(.headline)
            Text("Tap the Envelopes tab to get started.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding()
    }

    // MARK: - Derived data

    private var interval: DateInterval { visibleMonth.interval }

    private var totalBudgeted: Double {
        envelopes.reduce(0) { $0 + $1.budgetedAmount }
    }

    private var totalSpent: Double {
        envelopes.reduce(0) { $0 + $1.spent(in: interval) }
    }

    private var monthIncome: Double {
        let key = BudgetMonth.compositeKey(year: visibleMonth.year, month: visibleMonth.month)
        return budgetMonths.first(where: { $0.compositeKey == key })?.monthlyIncome ?? 0
    }

    private var donutSlices: [DonutChartView.Slice] {
        envelopes.compactMap { envelope -> DonutChartView.Slice? in
            let spent = envelope.spent(in: interval)
            guard spent > 0 else { return nil }
            return DonutChartView.Slice(
                id: envelope.id,
                name: envelope.name,
                amount: spent,
                color: Color(hexString: envelope.colorHex) ?? Theme.primary
            )
        }
    }
}
