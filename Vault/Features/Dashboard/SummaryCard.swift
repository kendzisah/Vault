import SwiftUI

// §12.2 anatomy item 2.
struct SummaryCard: View {

    let budgeted: Double
    let spent: Double
    let incomeBaseline: Double
    let extraIncome: Double
    let currencyCode: String

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .top, spacing: Theme.Spacing.md) {
                column("Budgeted", value: budgeted, color: Theme.textPrimary)
                divider
                column("Spent", value: spent, color: Theme.textPrimary)
                divider
                column("Left", value: left, color: leftColor)
            }
            VStack(spacing: 6) {
                AuroraProgressBar(value: progressFraction, tint: Theme.Aurora.violet, status: status, height: 8)
                HStack {
                    Text("\(percentUsed)% used")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                }
            }

            if showsIncomeRow {
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 0.5)
                incomeBreakdown
            }
        }
        .glassCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Monthly summary")
        .accessibilityValue(accessibilitySummary)
    }

    // MARK: - Income breakdown row

    private var totalIncome: Double { incomeBaseline + extraIncome }

    private var unallocated: Double { totalIncome - budgeted }

    private var showsIncomeRow: Bool { totalIncome > 0 }

    @ViewBuilder
    private var incomeBreakdown: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Monthly income")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(CurrencyFormatter.format(totalIncome, code: currencyCode))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
            }
            if extraIncome > 0 {
                HStack {
                    Text("Salary baseline")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Text(CurrencyFormatter.format(incomeBaseline, code: currencyCode))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.textSecondary)
                }
                HStack {
                    Text("Extras this month")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Text("+ " + CurrencyFormatter.format(extraIncome, code: currencyCode))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.success)
                }
            }
            HStack {
                Text(unallocated >= 0 ? "Unallocated" : "Over budget by")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(CurrencyFormatter.format(abs(unallocated), code: currencyCode))
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(unallocated >= 0 ? Theme.success : Theme.danger)
            }
        }
    }

    // MARK: - Stat columns

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.10))
            .frame(width: 0.5, height: 36)
    }

    private func column(_ caption: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption)
                .font(.caption2.weight(.semibold))
                .tracking(0.8)
                .textCase(.uppercase)
                .foregroundStyle(Theme.textSecondary)
            Text(CurrencyFormatter.format(value, code: currencyCode))
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var left: Double { budgeted - spent }

    private var status: EnvelopeStatus {
        if left < 0 { return .overspent }
        if budgeted > 0 && (left / budgeted) < 0.15 { return .nearLimit }
        return .onTrack
    }

    private var leftColor: Color {
        Theme.color(for: status)
    }

    private var progressFraction: Double {
        guard budgeted > 0 else { return 0 }
        return min(spent / budgeted, 1.0)
    }

    private var percentUsed: Int {
        guard budgeted > 0 else { return 0 }
        return Int((spent / budgeted) * 100)
    }

    private var accessibilitySummary: String {
        var parts: [String] = [
            "Budgeted \(CurrencyFormatter.format(budgeted, code: currencyCode))",
            "spent \(CurrencyFormatter.format(spent, code: currencyCode))",
            "\(CurrencyFormatter.format(left, code: currencyCode)) left"
        ]
        if showsIncomeRow {
            parts.append("income \(CurrencyFormatter.format(totalIncome, code: currencyCode))")
            if unallocated >= 0 {
                parts.append("\(CurrencyFormatter.format(unallocated, code: currencyCode)) unallocated")
            } else {
                parts.append("over budget by \(CurrencyFormatter.format(abs(unallocated), code: currencyCode))")
            }
        }
        return parts.joined(separator: ", ")
    }
}
