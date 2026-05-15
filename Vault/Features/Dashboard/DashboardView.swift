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
    @State private var pendingIncomeDelete: Transaction?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AuroraBackdrop().ignoresSafeArea()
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
                                incomeBaseline: incomeBaseline,
                                extraIncome: extraIncomeThisMonth,
                                currencyCode: settings.currencyCode
                            )
                            DonutChartView(slices: donutSlices)
                            if !incomeTransactionsThisMonth.isEmpty {
                                incomeSection
                            }
                            envelopeRows
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.bottom, 110)  // room for floating tab bar + fab
                }
                .scrollContentBackground(.hidden)
                if !envelopes.isEmpty {
                    fab
                        .padding(.trailing, Theme.Spacing.md)
                        .padding(.bottom, 96)
                }
            }
            .background(Color.clear)
            .navigationTitle(visibleMonth.isCurrent ? "This month" : visibleMonth.displayLabel)
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(.hidden, for: .navigationBar)
            .sheet(isPresented: $addingTransaction) {
                AddTransactionSheet(prefilledEnvelope: nil)
            }
            .alert("Delete this income entry?", isPresented: incomeDeleteBinding) {
                Button("Cancel", role: .cancel) { pendingIncomeDelete = nil }
                Button("Delete", role: .destructive) {
                    if let tx = pendingIncomeDelete {
                        context.delete(tx)
                        Haptics.warning()
                        WidgetSnapshotWriter.write(context: context, settings: settings)
                    }
                    pendingIncomeDelete = nil
                }
            } message: {
                Text("This can't be undone.")
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            Text("Overview")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(1.2)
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
                    .foregroundStyle(Theme.textPrimary)
            }
            .accessibilityLabel("Previous month")

            Text(visibleMonth.displayLabel)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
                .frame(minWidth: 110)

            Button {
                visibleMonth = visibleMonth.advanced(by: 1)
                Haptics.tap(.light)
            } label: {
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.textPrimary)
            }
            .accessibilityLabel("Next month")
        }
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(.ultraThinMaterial)
                .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 0.6))
        )
    }

    private var incomeSection: some View {
        let txs = incomeTransactionsThisMonth.sorted { $0.date > $1.date }
        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Income this month")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase)
                    .tracking(1.2)
                Spacer()
                Text("\(txs.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
            }
            VStack(spacing: 0) {
                ForEach(txs) { tx in
                    incomeRow(tx)
                    if tx.id != txs.last?.id {
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 0.5)
                            .padding(.leading, Theme.Spacing.lg + 40)
                    }
                }
            }
            .glassCard(padding: 0)
        }
    }

    private func incomeRow(_ tx: Transaction) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Theme.success.opacity(0.5), Theme.success.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 32, height: 32)
                    .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 0.6))
                Image(systemName: "arrow.down.left")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.note.isEmpty ? "Income" : tx.note)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(relativeDate(tx.date))
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Text("+ " + CurrencyFormatter.format(tx.amount, code: settings.currencyCode))
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(Theme.success)
            Button {
                pendingIncomeDelete = tx
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Theme.textTertiary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete income \(tx.note)")
        }
        .padding(Theme.Spacing.md)
    }

    private func relativeDate(_ date: Date) -> String {
        let cal = Calendar.current
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMM d")
        let absolute = f.string(from: date)
        if cal.isDateInToday(date) { return "Today · \(absolute)" }
        if cal.isDateInYesterday(date) { return "Yesterday · \(absolute)" }
        return absolute
    }

    private var incomeDeleteBinding: Binding<Bool> {
        Binding(
            get: { pendingIncomeDelete != nil },
            set: { if !$0 { pendingIncomeDelete = nil } }
        )
    }

    private var envelopeRows: some View {
        VStack(spacing: 0) {
            ForEach(envelopes) { envelope in
                NavigationLink(value: envelope) {
                    EnvelopeRowView(
                        envelope: envelope,
                        // Per-envelope cycle: a weekly envelope shows this week's
                        // progress, a monthly one shows this month's.
                        interval: envelope.currentCycleInterval(),
                        currencyCode: settings.currencyCode
                    )
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                }
                .buttonStyle(.plain)
                if envelope.id != envelopes.last?.id {
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 0.5)
                        .padding(.leading, Theme.Spacing.lg + 44)
                }
            }
        }
        .glassCard(padding: 0)
        .navigationDestination(for: Envelope.self) { envelope in
            EnvelopeDetailView(envelope: envelope)
        }
    }

    private var fab: some View {
        Button {
            addingTransaction = true
            Haptics.tap(.medium)
        } label: {
            ZStack {
                Circle()
                    .fill(Theme.Gradient.auroraButton)
                    .frame(width: 60, height: 60)
                    .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 0.75))
                    .shadow(color: Theme.Aurora.violet.opacity(0.55), radius: 18, y: 8)
                Image(systemName: "plus")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
            }
        }
        .accessibilityLabel("Add transaction")
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: "tray")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.textSecondary)
            Text("Set up your first envelope")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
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
        // Normalize to a monthly figure so weekly/biweekly envelopes contribute
        // a comparable share of the dashboard total.
        envelopes.reduce(0) { $0 + $1.monthlyBudgetEquivalent }
    }

    private var totalSpent: Double {
        envelopes.reduce(0) { $0 + $1.spent(in: interval) }
    }

    private var incomeBaseline: Double {
        let key = BudgetMonth.compositeKey(year: visibleMonth.year, month: visibleMonth.month)
        return budgetMonths.first(where: { $0.compositeKey == key })?.monthlyIncome ?? 0
    }

    private var extraIncomeThisMonth: Double {
        allTransactions
            .filter { $0.isIncome && interval.contains($0.date) }
            .reduce(0) { $0 + $1.amount }
    }

    private var incomeTransactionsThisMonth: [Transaction] {
        allTransactions.filter { $0.isIncome && interval.contains($0.date) }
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
