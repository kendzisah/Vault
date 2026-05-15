import SwiftUI

// Big-display amount input backed by the system `.decimalPad` keyboard.
// Replaces the custom in-app numpad — the visible 52pt rounded number is just
// a presentation layer over an invisible TextField that takes real keystrokes.
// Locale-aware: accepts the user's decimal separator (period or comma).
struct AmountField: View {

    @Binding var amount: Double
    var tint: Color = Theme.primary
    var maxDecimals: Int
    var currencyCode: String
    var autofocus: Bool = true
    var prefix: String = ""

    @State private var buffer: String = "0"
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            TextField("", text: $buffer)
                .keyboardType(.decimalPad)
                .focused($focused)
                .accessibilityLabel("Amount")
                .opacity(0.01)
                .frame(height: 1)

            Button {
                focused = true
                Haptics.tap(.light)
            } label: {
                Text(displayString)
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.white, tint.opacity(0.9)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: tint.opacity(0.45), radius: 18, y: 6)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.vertical, Theme.Spacing.sm)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .onAppear {
            buffer = bufferFromAmount(amount)
            if autofocus {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    focused = true
                }
            }
        }
        .onChange(of: buffer) { _, newValue in
            let sanitized = sanitizeBuffer(newValue)
            if sanitized != newValue {
                buffer = sanitized
                return
            }
            amount = amountFromBuffer()
        }
        .onChange(of: amount) { _, newValue in
            let formatted = bufferFromAmount(newValue)
            if formatted != buffer { buffer = formatted }
        }
        .toolbar {
            if focused {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = false }.fontWeight(.semibold)
                }
            }
        }
    }

    private var displayString: String {
        prefix + CurrencyFormatter.format(amount, code: currencyCode)
    }

    private var decimalSeparator: String {
        Locale.current.decimalSeparator ?? "."
    }

    private func sanitizeBuffer(_ raw: String) -> String {
        guard !raw.isEmpty else { return "0" }
        let sep = Character(decimalSeparator)
        var seenSeparator = false
        var out = ""
        for ch in raw {
            if ch.isNumber {
                out.append(ch)
            } else if (ch == sep || ch == "." || ch == ",") && !seenSeparator && maxDecimals > 0 {
                out.append(sep)
                seenSeparator = true
            }
        }
        if out.isEmpty { return "0" }
        if let dotIndex = out.firstIndex(of: sep) {
            let after = out.distance(from: out.index(after: dotIndex), to: out.endIndex)
            if after > maxDecimals {
                let cutEnd = out.index(out.index(after: dotIndex), offsetBy: maxDecimals)
                out = String(out[..<cutEnd])
            }
        }
        if out.count > 1, out.first == "0" {
            let secondIndex = out.index(after: out.startIndex)
            if out[secondIndex] != sep {
                out = String(out.drop(while: { $0 == "0" }))
                if out.isEmpty || out.first == sep { out = "0" + out }
            }
        }
        return out
    }

    private func amountFromBuffer() -> Double {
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
}
