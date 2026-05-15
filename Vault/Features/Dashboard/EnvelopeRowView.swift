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
            EnvelopeBadge(symbol: envelope.icon, tint: color, size: 44)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(envelope.name)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(envelope.cycle.perPeriodSuffix)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill(Color.white.opacity(0.08))
                        )
                    Spacer(minLength: Theme.Spacing.sm)
                    statusText(remaining: remaining, status: status)
                }
                HStack(spacing: 4) {
                    Text(CurrencyFormatter.format(spent, code: currencyCode))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                    Text("of " + CurrencyFormatter.format(envelope.budgetedAmount, code: currencyCode))
                        .foregroundStyle(Theme.textSecondary)
                        .monospacedDigit()
                }
                .font(.subheadline)
                AuroraProgressBar(value: fraction, tint: color, status: status, height: 6)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(envelope.name), \(envelope.cycle.displayName)")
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
