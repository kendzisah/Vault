import SwiftUI
import SwiftData
import Charts

// §12.4 — drill into one envelope. Header card → weekly bar chart → tx list → FAB.
struct EnvelopeDetailView: View {

    @Bindable var envelope: Envelope
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var context

    @State private var editing = false
    @State private var addingTransaction = false
    @State private var pendingDelete: Transaction?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AuroraBackdrop().ignoresSafeArea()
            ScrollView {
                VStack(spacing: Theme.Spacing.md) {
                    headerCard
                    barChartCard
                    transactionList
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            fab
                .padding(.trailing, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.md)
        }
        .navigationTitle(envelope.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { editing = true } label: { Image(systemName: "pencil") }
            }
        }
        .sheet(isPresented: $editing) {
            AddEnvelopeSheet(mode: .edit(envelope))
        }
        .sheet(isPresented: $addingTransaction) {
            AddTransactionSheet(prefilledEnvelope: envelope)
        }
        .alert("Delete transaction?", isPresented: deletingBinding) {
            Button("Cancel", role: .cancel) { pendingDelete = nil }
            Button("Delete", role: .destructive) {
                if let tx = pendingDelete {
                    context.delete(tx)
                    Haptics.warning()
                    WidgetSnapshotWriter.write(context: context, settings: settings)
                }
                pendingDelete = nil
            }
        } message: {
            Text("This can't be undone.")
        }
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    // MARK: - Cards

    private var headerCard: some View {
        let interval = envelope.currentCycleInterval()
        let spent = envelope.spent(in: interval)
        let remaining = envelope.remaining(in: interval)
        let fraction = envelope.progressFraction(in: interval)
        let status = envelope.status(in: interval)
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.md) {
                EnvelopeBadge(symbol: envelope.icon, tint: color, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(envelope.name)
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(CurrencyFormatter.format(envelope.budgetedAmount, code: settings.currencyCode) + " " + envelope.cycle.perPeriodSuffix)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .monospacedDigit()
                }
                Spacer()
            }

            AuroraProgressBar(value: fraction, tint: color, status: status, height: 8)

            HStack {
                Text(CurrencyFormatter.format(spent, code: settings.currencyCode) +
                     " of " +
                     CurrencyFormatter.format(envelope.budgetedAmount, code: settings.currencyCode))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(remaining < 0
                     ? "Over by " + CurrencyFormatter.format(abs(remaining), code: settings.currencyCode)
                     : CurrencyFormatter.format(remaining, code: settings.currencyCode) + " left")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.color(for: status))
            }
        }
        .glassCard()
    }

    private var barChartCard: some View {
        let cycle = envelope.cycle
        let buckets = envelope.currentCycleInterval()
            .splitIntoBuckets(cycle.chartBucketCount)
            .enumerated()
            .map { (idx, interval) -> WeeklyBucket in
                let value = envelope.transactions
                    .filter { !$0.isIncome && interval.contains($0.date) }
                    .reduce(0) { $0 + $1.amount }
                return WeeklyBucket(label: cycle.chartBucketLabel(index: idx), amount: value)
            }
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(cycle.periodNoun.capitalized)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(1.2)
            Chart(buckets) { bucket in
                BarMark(
                    x: .value("Week", bucket.label),
                    y: .value("Spent", bucket.amount)
                )
                .foregroundStyle(
                    LinearGradient(colors: [color, color.opacity(0.6)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .cornerRadius(6)
            }
            .frame(height: 140)
            .chartYAxis {
                AxisMarks(position: .trailing) { _ in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.08))
                    AxisValueLabel().foregroundStyle(Theme.textSecondary)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel().foregroundStyle(Theme.textSecondary)
                }
            }
            .accessibilityLabel("\(cycle.displayName) spending for \(envelope.name)")
        }
        .glassCard()
    }

    private var transactionList: some View {
        let recent = envelope.transactions
            .sorted { $0.date > $1.date }
        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Transactions")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase)
                    .tracking(1.2)
                Spacer()
                Text("\(recent.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
            }
            if recent.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    ForEach(recent) { tx in
                        transactionRow(tx)
                        if tx.id != recent.last?.id {
                            Rectangle()
                                .fill(Color.white.opacity(0.06))
                                .frame(height: 0.5)
                                .padding(.leading, 60)
                        }
                    }
                }
                .glassCard(padding: 0)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "tray")
                .font(.title2)
                .foregroundStyle(Theme.textSecondary)
            Text("No transactions yet")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
            Text("Tap + to add one to this envelope.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.lg)
        .glassCard()
    }

    private func transactionRow(_ tx: Transaction) -> some View {
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return HStack(spacing: Theme.Spacing.md) {
            EnvelopeBadge(symbol: envelope.icon, tint: color, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.note.isEmpty ? "Untitled" : tx.note)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(relativeDate(tx.date))
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Text(CurrencyFormatter.format(tx.amount, code: settings.currencyCode))
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Button {
                pendingDelete = tx
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Theme.textTertiary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete \(tx.note)")
        }
        .padding(Theme.Spacing.md)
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
        .accessibilityLabel("Add transaction to \(envelope.name)")
    }

    // MARK: - Helpers

    private struct WeeklyBucket: Identifiable {
        let id = UUID()
        let label: String
        let amount: Double
    }

    private var deletingBinding: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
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
}
