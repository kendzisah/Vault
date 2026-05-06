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
    @State private var visibleMonth: MonthRange = .current

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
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
        .background(Theme.background)
    }

    // MARK: - Cards

    private var headerCard: some View {
        let interval = visibleMonth.interval
        let spent = envelope.spent(in: interval)
        let remaining = envelope.remaining(in: interval)
        let fraction = envelope.progressFraction(in: interval)
        let status = envelope.status(in: interval)
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle().fill(color).frame(width: 64, height: 64)
                    Image(systemName: envelope.icon)
                        .font(.title)
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(envelope.name)
                        .font(.title2.weight(.semibold))
                    Text(CurrencyFormatter.format(envelope.budgetedAmount, code: settings.currencyCode) + " / month")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .monospacedDigit()
                }
                Spacer()
            }

            ProgressView(value: fraction)
                .progressViewStyle(.linear)
                .tint(Theme.color(for: status))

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
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
    }

    private var barChartCard: some View {
        let buckets = visibleMonth.weekIntervals().enumerated().map { (idx, interval) -> WeeklyBucket in
            let value = envelope.transactions
                .filter { !$0.isIncome && interval.contains($0.date) }
                .reduce(0) { $0 + $1.amount }
            return WeeklyBucket(label: "W\(idx + 1)", amount: value)
        }
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("This month")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.6)
            Chart(buckets) { bucket in
                BarMark(
                    x: .value("Week", bucket.label),
                    y: .value("Spent", bucket.amount)
                )
                .foregroundStyle(color)
                .cornerRadius(4)
            }
            .frame(height: 140)
            .chartYAxis {
                AxisMarks(position: .trailing) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .accessibilityLabel("Weekly spending for \(envelope.name)")
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
    }

    private var transactionList: some View {
        let recent = envelope.transactions
            .sorted { $0.date > $1.date }
        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Transactions")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.6)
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
                            Divider().padding(.leading, Theme.Spacing.lg)
                        }
                    }
                }
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "tray")
                .font(.title2)
                .foregroundStyle(Theme.textSecondary)
            Text("No transactions yet")
                .font(.headline)
            Text("Tap + to add one to this envelope.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.lg)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
    }

    private func transactionRow(_ tx: Transaction) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Color(hexString: envelope.colorHex)?.opacity(0.18) ?? Theme.primaryLight)
                    .frame(width: 32, height: 32)
                Image(systemName: envelope.icon)
                    .font(.caption)
                    .foregroundStyle(Color(hexString: envelope.colorHex) ?? Theme.primary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.note.isEmpty ? "Untitled" : tx.note)
                    .font(.subheadline)
                    .lineLimit(1)
                Text(relativeDate(tx.date))
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Text(CurrencyFormatter.format(tx.amount, code: settings.currencyCode))
                .font(.subheadline.monospacedDigit())
            Button {
                pendingDelete = tx
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Theme.textSecondary)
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
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Theme.primary, in: Circle())
                .shadow(color: Theme.primary.opacity(0.4), radius: 8, y: 4)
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
