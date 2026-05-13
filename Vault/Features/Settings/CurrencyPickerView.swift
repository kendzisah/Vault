import SwiftUI

// §12.8 — currency picker. Onboarding passes `onCompletion` to keep the
// view inline rather than dismissing a sheet.
struct CurrencyPickerView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var search: String = ""

    var onCompletion: ((String) -> Void)? = nil

    var body: some View {
        List(filtered, id: \.self) { code in
            Button {
                settings.currencyCode = code
                Haptics.tap(.light)
                if let onCompletion {
                    onCompletion(code)
                } else {
                    dismiss()
                }
            } label: {
                HStack {
                    Text(code)
                        .font(.body.monospaced())
                        .foregroundStyle(Theme.textPrimary)
                    Text(name(for: code))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    if settings.currencyCode == code {
                        Image(systemName: "checkmark")
                            .foregroundStyle(Theme.primary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .searchable(text: $search, prompt: "Search currencies")
        .navigationTitle("Currency")
        .navigationBarTitleDisplayMode(.large)
    }

    private var allCodes: [String] {
        Locale.commonISOCurrencyCodes.sorted()
    }

    private var filtered: [String] {
        let trimmed = search.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return allCodes }
        let lower = trimmed.lowercased()
        return allCodes.filter { code in
            code.lowercased().contains(lower) ||
            name(for: code).lowercased().contains(lower)
        }
    }

    private func name(for code: String) -> String {
        Locale.current.localizedString(forCurrencyCode: code) ?? code
    }
}
