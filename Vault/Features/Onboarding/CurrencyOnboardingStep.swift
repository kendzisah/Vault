import SwiftUI

// §5.4 — currency picker step. Uses its own inline list rather than the
// standalone CurrencyPickerView so the search field, rows, and outer card
// share one cohesive radius / surface, instead of stacking three independent
// rounded panels on top of each other inside the onboarding chrome.
struct CurrencyOnboardingStep: View {

    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator

    @State private var search: String = ""
    @FocusState private var searchFocused: Bool

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.currencyTitle,
            subtitle: OnboardingCopy.currencySubtitle,
            totalSteps: 6,
            currentStep: 0,
            canGoBack: false,
            onSkip: { coordinator.skip() },
            primaryTitle: "Continue",
            primaryEnabled: true,
            onPrimary: {
                searchFocused = false
                coordinator.advance()
            }
        ) {
            VStack(spacing: 0) {
                searchField
                Rectangle()
                    .fill(Color.white.opacity(0.06))
                    .frame(height: 0.5)
                currencyList
            }
            .glassCard(padding: 0)
            .frame(minHeight: 380)
        }
    }

    // MARK: - Subviews

    private var searchField: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
            TextField("Search currencies", text: $search)
                .focused($searchFocused)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.textPrimary)
            if !search.isEmpty {
                Button {
                    search = ""
                    Haptics.tap(.light)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm + 2)
    }

    private var currencyList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(filtered.enumerated()), id: \.element) { idx, code in
                    Button {
                        settings.currencyCode = code
                        Haptics.tap(.light)
                    } label: {
                        row(for: code)
                    }
                    .buttonStyle(.plain)
                    if idx < filtered.count - 1 {
                        Rectangle()
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 0.5)
                            .padding(.leading, Theme.Spacing.md)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private func row(for code: String) -> some View {
        let isSelected = settings.currencyCode == code
        return HStack(spacing: Theme.Spacing.sm) {
            Text(code)
                .font(.body.monospaced().weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 52, alignment: .leading)
            Text(name(for: code))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
            Spacer(minLength: Theme.Spacing.sm)
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.Aurora.violet)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm + 2)
        .contentShape(Rectangle())
        .background(
            isSelected
                ? AnyShapeStyle(LinearGradient(
                    colors: [Theme.Aurora.violet.opacity(0.18), Theme.Aurora.magenta.opacity(0.10)],
                    startPoint: .leading,
                    endPoint: .trailing
                  ))
                : AnyShapeStyle(Color.clear)
        )
    }

    // MARK: - Data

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
