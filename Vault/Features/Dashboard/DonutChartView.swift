import SwiftUI
import Charts

// §13.3 — donut chart that auto-hides 0-spend envelopes; §14.2 VoiceOver summary;
// §14.3 motion-aware draw.
struct DonutChartView: View {

    struct Slice: Identifiable {
        let id: UUID
        let name: String
        let amount: Double
        let color: Color
    }

    let slices: [Slice]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animationProgress: Double = 0

    var body: some View {
        let total = slices.reduce(0) { $0 + $1.amount }

        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(alignment: .center, spacing: Theme.Spacing.md) {
                if total == 0 {
                    placeholder
                } else {
                    chart(total: total)
                        .frame(width: 140, height: 140)
                    legend(total: total)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Spending breakdown by envelope")
        .accessibilityValue(accessibilitySummary(total: total))
    }

    private func chart(total: Double) -> some View {
        Chart(slices) { slice in
            SectorMark(
                angle: .value("Spent", slice.amount * animationProgress),
                innerRadius: .ratio(0.6),
                angularInset: 1.2
            )
            .foregroundStyle(slice.color)
            .cornerRadius(2)
        }
        .chartLegend(.hidden)
        .onAppear {
            if reduceMotion {
                animationProgress = 1
            } else {
                withAnimation(.easeOut(duration: 0.6)) {
                    animationProgress = 1
                }
            }
        }
    }

    private func legend(total: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(slices.prefix(5)) { slice in
                HStack(spacing: 8) {
                    Circle().fill(slice.color).frame(width: 10, height: 10)
                    Text(slice.name)
                        .font(.subheadline)
                        .lineLimit(1)
                    Spacer()
                    Text(percent(slice.amount, of: total))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private var placeholder: some View {
        Text("Nothing spent yet this month.")
            .font(.subheadline)
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func percent(_ part: Double, of whole: Double) -> String {
        guard whole > 0 else { return "0%" }
        return "\(Int((part / whole) * 100))%"
    }

    private func accessibilitySummary(total: Double) -> String {
        guard total > 0 else { return "Nothing spent yet" }
        return slices.map { "\($0.name) \(percent($0.amount, of: total))" }.joined(separator: ", ")
    }
}
