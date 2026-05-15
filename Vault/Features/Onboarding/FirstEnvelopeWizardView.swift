import SwiftUI
import SwiftData

// §5.7 — multi-step internal wizard. On Done writes via EnvelopeRepository.create.
struct FirstEnvelopeWizardView: View {

    enum WizardStep: Int, CaseIterable {
        case name, frequency, amount, recap, success
    }

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var inner: WizardStep = .name
    @State private var name: String = ""
    @State private var frequency: BudgetCycle = .monthly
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
                    .foregroundStyle(Theme.textPrimary)
                    .glassCard()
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
                ForEach(BudgetCycle.allCases) { f in
                    let isSelected = frequency == f
                    Button {
                        frequency = f
                        Haptics.tap(.light)
                    } label: {
                        HStack {
                            Text(f.displayName)
                                .font(.body)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.3))
                        }
                        .padding(Theme.Spacing.md)
                        .background(
                            Group {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                                        .fill(Theme.Gradient.auroraButton)
                                } else {
                                    RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                }
                            }
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                                .stroke(Color.white.opacity(isSelected ? 0.3 : 0.12), lineWidth: 0.75)
                        )
                        .shadow(color: isSelected ? Theme.Aurora.violet.opacity(0.45) : .clear, radius: 16, y: 8)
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
                AmountField(
                    amount: $amount,
                    tint: Theme.Aurora.violet,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode),
                    currencyCode: settings.currencyCode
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
                recapRow(label: "Frequency", value: frequency.displayName) { inner = .frequency }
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
                        .fill(
                            RadialGradient(colors: [Theme.Aurora.emerald.opacity(0.55), .clear],
                                           center: .center, startRadius: 10, endRadius: 130)
                        )
                        .frame(width: 240, height: 240)
                        .blur(radius: 10)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 96, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .shadow(color: Theme.Aurora.emerald.opacity(0.7), radius: 16)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, Theme.Spacing.xl)

                Text(OnboardingCopy.firstEnvelopeSuccessTitle)
                    .font(.system(.title2, design: .rounded).weight(.bold))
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
                    .foregroundStyle(Theme.Aurora.violet)
            }
            .glassCard()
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
            cycle: frequency,
            in: context
        )
        settings.defaultEnvelopeFrequency = frequency.rawValue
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
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.vertical, Theme.Spacing.sm)
                            .background(
                                Capsule().fill(.ultraThinMaterial)
                                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.6))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
