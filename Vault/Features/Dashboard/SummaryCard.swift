import SwiftUI

// §12.2 anatomy item 2.
struct SummaryCard: View {

    let budgeted: Double
    let spent: Double
    let income: Double
    let currencyCode: String

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .top, spacing: Theme.Spacing.md) {
                column("Budgeted", value: budgeted, color: Theme.textPrimary)
                Divider().frame(maxHeight: 36)
                column("Spent", value: spent, color: Theme.textPrimary)
                Divider().frame(maxHeight: 36)
                column("Left", value: left, color: leftColor)
            }
            VStack(spacing: 6) {
                ProgressView(value: progressFraction)
                    .progressViewStyle(.linear)
                    .tint(leftColor)
                HStack {
                    Text("\(percentUsed)% used")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Text("Income: " + CurrencyFormatter.format(income, code: currencyCode))
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Monthly summary")
        .accessibilityValue("Budgeted \(CurrencyFormatter.format(budgeted, code: currencyCode)), spent \(CurrencyFormatter.format(spent, code: currencyCode)), \(CurrencyFormatter.format(left, code: currencyCode)) left")
    }

    private func column(_ caption: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Text(CurrencyFormatter.format(value, code: currencyCode))
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var left: Double { budgeted - spent }

    private var leftColor: Color {
        if left < 0 { return Theme.danger }
        if budgeted > 0 && (left / budgeted) < 0.15 { return Theme.warning }
        return Theme.success
    }

    private var progressFraction: Double {
        guard budgeted > 0 else { return 0 }
        return min(spent / budgeted, 1.0)
    }

    private var percentUsed: Int {
        guard budgeted > 0 else { return 0 }
        return Int((spent / budgeted) * 100)
    }
}
