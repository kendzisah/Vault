import SwiftUI
import SwiftData

// §5.7 — multi-step internal wizard. On Done writes via EnvelopeRepository.create.
struct FirstEnvelopeWizardView: View {

    enum WizardStep: Int, CaseIterable {
        case name, frequency, amount, recap, success
    }

    enum Frequency: String, CaseIterable, Identifiable {
        case monthly = "Monthly"
        case weekly = "Weekly"
        case biweekly = "Every 2 weeks"
        case payday = "Payday"
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var inner: WizardStep = .name
    @State private var name: String = ""
    @State private var frequency: Frequency = .monthly
    @State private var amount: Double = 0

    var body: some View {
        switch inner {
        case .name:      nameStep
        case .frequency: frequencyStep
        case .amount:    amountStep
        case .recap:     recapStep
        case .success:   successStep
        }
    }

    private var nameStep: some View {
        OnboardingChrome(
            title: OnboardingCopy.firstEnvelopeNameTitle,
            totalSteps: 5,
            currentStep: 0,
            canGoBack: coordinator.canGoBack(),
            onBack: { coordinator.back() },
            primaryTitle: "Next",
            primaryEnabled: !name.trimmingCharacters(in: .whitespaces).isEmpty,
            onPrimary: { inner = .frequency }
        ) {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                TextField("Groceries", text: $name)
                    .textInputAutocapitalization(.words)
                    .padding(Theme.Spacing.md)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
                    .accessibilityLabel("Envelope name")

                Text("Suggestions")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                FlowingChips(items: OnboardingCopy.envelopeNameSuggestions) { suggestion in
                    name = suggestion
                    Haptics.tap(.light)
                }
            }
        }
    }

    private var frequencyStep: some View {
        OnboardingChrome(
            title: OnboardingCopy.firstEnvelopeFrequencyTitle,
            totalSteps: 5,
            currentStep: 1,
            canGoBack: true,
            onBack: { inner = .name },
            primaryTitle: "Next",
            primaryEnabled: true,
            onPrimary: { inner = .amount }
        ) {
            VStack(spacing: Theme.Spacing.xs) {
                ForEach(Frequency.allCases) { f in
                    Button {
                        frequency = f
                        Haptics.tap(.light)
                    } label: {
                        HStack {
                            Text(f.rawValue)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Image(systemName: frequency == f ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(frequency == f ? Theme.primary : Theme.separator)
                        }
                        .padding(Theme.Spacing.md)
                        .background(
                            (frequency == f ? Theme.primaryLight : Theme.surface),
                            in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var amountStep: some View {
        OnboardingChrome(
            title: OnboardingCopy.firstEnvelopeAmountTitle,
            totalSteps: 5,
            currentStep: 2,
            canGoBack: true,
            onBack: { inner = .frequency },
            primaryTitle: "Next",
            primaryEnabled: true,
            onPrimary: { inner = .recap }
        ) {
            VStack(spacing: Theme.Spacing.md) {
                AmountTextField(
                    amount: $amount,
                    tint: Theme.primary,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode)
                )
            }
        }
    }

    private var recapStep: some View {
        OnboardingChrome(
            title: OnboardingCopy.firstEnvelopeRecapTitle,
            totalSteps: 5,
            currentStep: 3,
            canGoBack: true,
            onBack: { inner = .amount },
            primaryTitle: "Done",
            primaryEnabled: true,
            onPrimary: { create() }
        ) {
            VStack(spacing: Theme.Spacing.xs) {
                recapRow(label: "Name",      value: name) { inner = .name }
                recapRow(label: "Frequency", value: frequency.rawValue) { inner = .frequency }
                recapRow(label: "Amount",
                         value: CurrencyFormatter.format(amount, code: settings.currencyCode)) {
                    inner = .amount
                }
            }
        }
    }

    private var successStep: some View {
        OnboardingChrome(
            totalSteps: 5,
            currentStep: 4,
            canGoBack: false,
            primaryTitle: OnboardingCopy.firstEnvelopeSuccessCTA,
            primaryEnabled: true,
            onPrimary: { coordinator.advance() }
        ) {
            VStack(spacing: Theme.Spacing.lg) {
                ZStack {
                    Circle()
                        .fill(Theme.success.opacity(0.12))
                        .frame(width: 160, height: 160)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 80, weight: .semibold))
                        .foregroundStyle(Theme.success)
                        .scaleEffect(reduceMotion ? 1.0 : 1.0)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, Theme.Spacing.xl)

                Text(OnboardingCopy.firstEnvelopeSuccessTitle)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func recapRow(label: String, value: String, edit: @escaping () -> Void) -> some View {
        Button(action: { Haptics.tap(.light); edit() }) {
            HStack {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Image(systemName: "pencil")
                    .foregroundStyle(Theme.primary)
            }
            .padding(Theme.Spacing.md)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
        }
        .buttonStyle(.plain)
    }

    private func create() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        EnvelopeRepository.create(
            name: trimmed,
            budgetedAmount: amount,
            colorHex: Theme.envelopeColorHexes[0],
            icon: "tray.fill",
            in: context
        )
        settings.defaultEnvelopeFrequency = frequency.rawValue.lowercased()
        Haptics.success()
        WidgetSnapshotWriter.write(context: context, settings: settings)
        inner = .success
    }
}

// Lightweight chip wrap layout for name suggestions.
private struct FlowingChips: View {
    let items: [String]
    let onTap: (String) -> Void

    var body: some View {
        // Simple horizontal scroll keeps layout deterministic across Dynamic Type.
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.sm) {
                ForEach(items, id: \.self) { item in
                    Button(action: { onTap(item) }) {
                        Text(item)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.primary)
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.vertical, Theme.Spacing.sm)
                            .background(Theme.primaryLight, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
