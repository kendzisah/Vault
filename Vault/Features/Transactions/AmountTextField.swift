import SwiftUI

// §12.5 anatomy items 3 + 10 — the custom numpad and amount display.
// Keeps an internal string buffer so we never accidentally drop trailing zeros
// the user typed (e.g. "1.50" stays as "1.50" rather than "1.5"). Read out
// as a Double via the binding.
struct AmountTextField: View {

    @Binding var amount: Double
    var tint: Color = Theme.primary
    var maxDecimals: Int

    @State private var buffer: String = "0"
    @ScaledMetric(relativeTo: .title) private var keyHeight: CGFloat = 58

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            display
            keypad
        }
        .onChange(of: amount) { _, newValue in
            // External writes (Cancel reset, MRU prefill) — refresh buffer.
            let formatted = bufferFromAmount(newValue)
            if formatted != buffer { buffer = formatted }
        }
        .onAppear {
            buffer = bufferFromAmount(amount)
        }
    }

    // MARK: - Display

    private var display: some View {
        Text(displayString)
            .font(.system(size: 52, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Amount")
            .accessibilityValue(buffer)
    }

    private var displayString: String {
        // Always show a leading currency-style sign? §12.5 shows just the number,
        // brand-colored by mode. Keep this clean — outer view supplies code/decoration.
        return buffer
    }

    // MARK: - Keypad

    private var keypad: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.sm), count: 3)
        return LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
            ForEach(keys) { key in
                key.button(height: keyHeight, action: { handle(key) })
            }
        }
    }

    private var keys: [Key] {
        var rows: [Key] = (1...9).map { .digit($0) }
        rows += [
            maxDecimals > 0 ? .decimal : .blank,
            .digit(0),
            .backspace
        ]
        return rows
    }

    private func handle(_ key: Key) {
        Haptics.tap(.light)
        switch key {
        case let .digit(n):
            if buffer == "0" {
                buffer = "\(n)"
            } else {
                guard !exceedsDecimals(appending: "\(n)") else { return }
                buffer.append("\(n)")
            }
        case .decimal:
            if !buffer.contains(decimalSeparator) {
                buffer.append(decimalSeparator)
            }
        case .backspace:
            if buffer.count > 1 {
                buffer.removeLast()
            } else {
                buffer = "0"
            }
        case .blank:
            return
        }
        amount = amountFromBuffer()
    }

    private func exceedsDecimals(appending: String) -> Bool {
        guard maxDecimals >= 0 else { return false }
        if let dotIndex = buffer.firstIndex(of: Character(decimalSeparator)) {
            let after = buffer.distance(from: buffer.index(after: dotIndex), to: buffer.endIndex)
            return after >= maxDecimals
        }
        return false
    }

    private var decimalSeparator: String {
        Locale.current.decimalSeparator ?? "."
    }

    private func amountFromBuffer() -> Double {
        // Use locale-aware parser so "1,50" works in EUR-formatted regions.
        let f = NumberFormatter()
        f.locale = .current
        f.numberStyle = .decimal
        f.maximumFractionDigits = maxDecimals
        return f.number(from: buffer)?.doubleValue ?? 0
    }

    private func bufferFromAmount(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = .current
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = maxDecimals
        f.usesGroupingSeparator = false
        return f.string(from: NSNumber(value: value)) ?? "0"
    }

    // MARK: - Key model

    enum Key: Identifiable, Hashable {
        case digit(Int)
        case decimal
        case backspace
        case blank

        var id: String {
            switch self {
            case let .digit(n):  return "d\(n)"
            case .decimal:       return "decimal"
            case .backspace:     return "backspace"
            case .blank:         return "blank"
            }
        }

        var label: String {
            switch self {
            case let .digit(n):  return "\(n)"
            case .decimal:       return Locale.current.decimalSeparator ?? "."
            case .backspace:     return "⌫"
            case .blank:         return ""
            }
        }

        var accessibilityLabel: String {
            switch self {
            case let .digit(n):
                let words = ["Zero","One","Two","Three","Four","Five","Six","Seven","Eight","Nine"]
                return words[n]
            case .decimal:       return "Decimal"
            case .backspace:     return "Backspace"
            case .blank:         return ""
            }
        }

        @ViewBuilder
        func button(height: CGFloat, action: @escaping () -> Void) -> some View {
            switch self {
            case .blank:
                Color.clear.frame(height: height)
            default:
                Button(action: action) {
                    Text(label)
                        .font(.system(size: 26, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: height)
                        .background(Theme.surfaceAlt,
                                    in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
                        .shadow(color: Color.black.opacity(0.06), radius: 1, y: 1)
                }
                .accessibilityLabel(accessibilityLabel)
                .buttonStyle(.plain)
                .frame(minHeight: Theme.Shape.minTapTarget)
            }
        }
    }
}
