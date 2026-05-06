import SwiftUI

// §12.2 envelope rows.
struct EnvelopeRowView: View {

    let envelope: Envelope
    let interval: DateInterval
    let currencyCode: String

    var body: some View {
        let spent = envelope.spent(in: interval)
        let remaining = envelope.remaining(in: interval)
        let fraction = envelope.progressFraction(in: interval)
        let status = envelope.status(in: interval)
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary

        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(color)
                    .frame(width: 40, height: 40)
                Image(systemName: envelope.icon)
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(envelope.name)
                        .font(.headline)
                    Spacer(minLength: Theme.Spacing.sm)
                    statusText(remaining: remaining, status: status)
                }
                HStack(spacing: 4) {
                    Text(CurrencyFormatter.format(spent, code: currencyCode))
                        .monospacedDigit()
                    Text("of " + CurrencyFormatter.format(envelope.budgetedAmount, code: currencyCode))
                        .foregroundStyle(Theme.textSecondary)
                        .monospacedDigit()
                }
                .font(.subheadline)
                ProgressView(value: fraction)
                    .progressViewStyle(.linear)
                    .tint(Theme.color(for: status))
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(envelope.name)")
        .accessibilityValue(accessibilityValue(spent: spent, remaining: remaining, fraction: fraction, status: status))
    }

    private func statusText(remaining: Double, status: EnvelopeStatus) -> some View {
        Group {
            switch status {
            case .overspent:
                Text("Over by " + CurrencyFormatter.format(abs(remaining), code: currencyCode))
            default:
                Text(CurrencyFormatter.format(remaining, code: currencyCode) + " left")
            }
        }
        .font(.subheadline.monospacedDigit())
        .foregroundStyle(Theme.color(for: status))
    }

    private func accessibilityValue(spent: Double, remaining: Double, fraction: Double, status: EnvelopeStatus) -> String {
        let pct = Int(fraction * 100)
        let statusWord: String = {
            switch status {
            case .onTrack:    return "on track"
            case .nearLimit:  return "near limit"
            case .overspent:  return "overspent"
            }
        }()
        return "\(pct)% used, \(statusWord)"
    }
}
