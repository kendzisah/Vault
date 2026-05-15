import SwiftUI
import SwiftData

// §12.6 — create or edit an envelope.
struct AddEnvelopeSheet: View {

    enum Mode: Equatable {
        case new
        case edit(Envelope)
    }

    let mode: Mode

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings

    @State private var name: String = ""
    @State private var budget: Double = 0
    @State private var icon: String = "tray.fill"
    @State private var colorHex: String = Theme.envelopeColorHexes[0]
    @State private var cycle: BudgetCycle = .monthly
    @FocusState private var nameFocused: Bool
    @State private var showingBudgetSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackdrop().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                        preview

                        section("Name") {
                            TextField("Groceries", text: $name)
                                .focused($nameFocused)
                                .textInputAutocapitalization(.words)
                                .foregroundStyle(Theme.textPrimary)
                                .padding(Theme.Spacing.md)
                        }

                        section("Resets") {
                            cyclePicker.padding(Theme.Spacing.md)
                        }

                        section("Budget") {
                            VStack(spacing: 0) {
                                Button {
                                    showingBudgetSheet = true
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Budgeted")
                                                .foregroundStyle(Theme.textPrimary)
                                            Text("per \(cycle.shortNoun)")
                                                .font(.caption)
                                                .foregroundStyle(Theme.textSecondary)
                                        }
                                        Spacer()
                                        Text(CurrencyFormatter.format(budget, code: settings.currencyCode))
                                            .foregroundStyle(Theme.textSecondary)
                                            .monospacedDigit()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                    .padding(Theme.Spacing.md)
                                }
                                .buttonStyle(.plain)
                                if budget == 0 {
                                    Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5)
                                    Text("No budget — won't appear on dashboard charts")
                                        .font(.footnote)
                                        .foregroundStyle(Theme.textSecondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(Theme.Spacing.md)
                                }
                            }
                        }

                        section("Icon") {
                            iconPicker.padding(Theme.Spacing.md)
                        }

                        section("Color") {
                            colorPicker.padding(Theme.Spacing.md)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.md)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(titleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) {
                        nameFocused = false
                        dismiss()
                    }
                    .foregroundStyle(Theme.textPrimary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Aurora.violet)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { nameFocused = false }
                        .foregroundStyle(Theme.Aurora.violet)
                }
            }
            .sheet(isPresented: $showingBudgetSheet) {
                NumpadBudgetSheet(amount: $budget, currencyCode: settings.currencyCode)
            }
            .onAppear(perform: prefill)
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 4)
            content()
                .glassCard(padding: 0)
        }
    }

    // MARK: - Preview

    private var preview: some View {
        HStack(spacing: Theme.Spacing.md) {
            EnvelopeBadge(symbol: icon, tint: Color(hexString: colorHex) ?? Theme.primary, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(name.isEmpty ? "New envelope" : name)
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(CurrencyFormatter.format(budget, code: settings.currencyCode) + " " + cycle.perPeriodSuffix)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
            Spacer()
        }
        .glassCard()
    }

    // MARK: - Pickers

    private static let availableIcons: [String] = [
        "tray.fill", "cart.fill", "fork.knife", "house.fill",
        "car.fill", "tram.fill", "fuelpump.fill", "bag.fill",
        "gift.fill", "creditcard.fill", "bolt.fill", "flame.fill",
        "drop.fill", "wifi", "phone.fill", "tv.fill",
        "pawprint.fill", "leaf.fill", "heart.fill", "stethoscope",
        "graduationcap.fill", "book.fill", "gamecontroller.fill", "ellipsis.circle.fill"
    ]

    private var iconPicker: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.sm), count: 5)
        return LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
            ForEach(Self.availableIcons, id: \.self) { symbol in
                let isSelected = icon == symbol
                Button {
                    icon = symbol
                    Haptics.tap(.light)
                } label: {
                    Image(systemName: symbol)
                        .font(.title3)
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            Group {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Theme.Gradient.auroraButton)
                                } else {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.white.opacity(0.06))
                                }
                            }
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.white.opacity(isSelected ? 0.32 : 0.10), lineWidth: 0.6)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Icon \(symbol)")
            }
        }
    }

    private var cyclePicker: some View {
        VStack(spacing: Theme.Spacing.xs) {
            ForEach(BudgetCycle.allCases) { option in
                let isSelected = cycle == option
                Button {
                    cycle = option
                    Haptics.tap(.light)
                } label: {
                    HStack {
                        Text(option.displayName)
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.3))
                    }
                    .padding(Theme.Spacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isSelected
                                  ? AnyShapeStyle(Theme.Gradient.auroraButton)
                                  : AnyShapeStyle(Color.white.opacity(0.06)))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.white.opacity(isSelected ? 0.32 : 0.10), lineWidth: 0.6)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var colorPicker: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.sm), count: 5)
        return LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
            ForEach(Theme.envelopeColorHexes, id: \.self) { hex in
                let isSelected = colorHex == hex
                let color = Color(hexString: hex) ?? Theme.primary
                Button {
                    colorHex = hex
                    Haptics.tap(.light)
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(colors: [color, color.opacity(0.6)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .frame(width: 32, height: 32)
                            .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 0.6))
                        if isSelected {
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                                .frame(width: 40, height: 40)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Color \(hex)")
            }
        }
    }

    // MARK: - Actions

    private var titleText: String {
        switch mode {
        case .new:    return "New envelope"
        case .edit:   return "Edit envelope"
        }
    }

    private func prefill() {
        switch mode {
        case .new:
            // Rotate envelope colors based on existing count for visual variety.
            let descriptor = FetchDescriptor<Envelope>(sortBy: [SortDescriptor(\.sortOrder)])
            let count = (try? context.fetchCount(descriptor)) ?? 0
            colorHex = Theme.envelopeColorHexes[count % Theme.envelopeColorHexes.count]
            // Seed cycle from the user's last choice (recorded in the wizard).
            cycle = BudgetCycle(rawValue: settings.defaultEnvelopeFrequency) ?? .monthly
            nameFocused = true
        case let .edit(envelope):
            name = envelope.name
            budget = envelope.budgetedAmount
            icon = envelope.icon
            colorHex = envelope.colorHex
            cycle = envelope.cycle
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        switch mode {
        case .new:
            EnvelopeRepository.create(
                name: trimmed,
                budgetedAmount: budget,
                colorHex: colorHex,
                icon: icon,
                cycle: cycle,
                in: context
            )
        case let .edit(envelope):
            envelope.name = trimmed
            envelope.budgetedAmount = budget
            envelope.colorHex = colorHex
            envelope.icon = icon
            if envelope.cycle != cycle {
                envelope.resetCycle = cycle.rawValue
                // Reseat the anchor at the moment of change for non-monthly
                // cycles, so the new period starts now rather than from the
                // envelope's original creation date.
                envelope.cycleAnchor = (cycle == .monthly) ? nil : .now
            }
        }
        settings.defaultEnvelopeFrequency = cycle.rawValue
        Haptics.success()
        nameFocused = false
        dismiss()
    }
}

// Small modal numpad sheet for entering a budget amount.
private struct NumpadBudgetSheet: View {
    @Binding var amount: Double
    let currencyCode: String
    @Environment(\.dismiss) private var dismiss

    @State private var working: Double = 0

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackdrop().ignoresSafeArea()
                VStack(spacing: Theme.Spacing.lg) {
                    Text(currencyCode)
                        .font(.caption2.weight(.semibold))
                        .tracking(1.2)
                        .textCase(.uppercase)
                        .foregroundStyle(Theme.textSecondary)
                    AmountField(
                        amount: $working,
                        tint: Theme.Aurora.violet,
                        maxDecimals: CurrencyFormatter.decimalDigits(for: currencyCode),
                        currencyCode: currencyCode
                    )
                    .padding(.horizontal, Theme.Spacing.md)
                    Spacer(minLength: 0)
                }
                .padding(.top, Theme.Spacing.lg)
            }
            .navigationTitle("Monthly budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textPrimary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        amount = working
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Aurora.violet)
                }
            }
            .onAppear { working = amount }
        }
        .presentationDetents([.medium])
    }
}
