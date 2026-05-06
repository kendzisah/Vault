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
    @FocusState private var nameFocused: Bool
    @State private var showingBudgetSheet = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    preview
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Theme.Spacing.md, trailing: 0))
                }

                Section("Name") {
                    TextField("Groceries", text: $name)
                        .focused($nameFocused)
                        .textInputAutocapitalization(.words)
                }

                Section("Monthly budget") {
                    Button {
                        showingBudgetSheet = true
                    } label: {
                        HStack {
                            Text("Budgeted")
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text(CurrencyFormatter.format(budget, code: settings.currencyCode))
                                .foregroundStyle(Theme.textSecondary)
                                .monospacedDigit()
                        }
                    }
                    if budget == 0 {
                        Text("No budget — won't appear on dashboard charts")
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }

                Section("Icon") {
                    iconPicker
                }

                Section("Color") {
                    colorPicker
                }
            }
            .navigationTitle(titleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingBudgetSheet) {
                NumpadBudgetSheet(amount: $budget, currencyCode: settings.currencyCode)
            }
            .onAppear(perform: prefill)
        }
    }

    // MARK: - Preview

    private var preview: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Color(hexString: colorHex) ?? Theme.primary)
                    .frame(width: 56, height: 56)
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(name.isEmpty ? "New envelope" : name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(CurrencyFormatter.format(budget, code: settings.currencyCode) + " / month")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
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
        let columns = Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.sm), count: 6)
        return LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
            ForEach(Self.availableIcons, id: \.self) { symbol in
                Button {
                    icon = symbol
                    Haptics.tap(.light)
                } label: {
                    Image(systemName: symbol)
                        .font(.title3)
                        .foregroundStyle(icon == symbol ? Color.white : Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(
                            (icon == symbol ? Theme.primary : Theme.surfaceAlt),
                            in: RoundedRectangle(cornerRadius: Theme.Shape.chipRadius)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Icon \(symbol)")
            }
        }
    }

    private var colorPicker: some View {
        HStack(spacing: Theme.Spacing.sm) {
            ForEach(Theme.envelopeColorHexes, id: \.self) { hex in
                Button {
                    colorHex = hex
                    Haptics.tap(.light)
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color(hexString: hex) ?? Theme.primary)
                            .frame(width: 30, height: 30)
                        if colorHex == hex {
                            Circle()
                                .stroke(Theme.textPrimary, lineWidth: 2)
                                .frame(width: 36, height: 36)
                        }
                    }
                    .frame(width: 44, height: 44)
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
            nameFocused = true
        case let .edit(envelope):
            name = envelope.name
            budget = envelope.budgetedAmount
            icon = envelope.icon
            colorHex = envelope.colorHex
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        switch mode {
        case .new:
            let descriptor = FetchDescriptor<Envelope>(sortBy: [SortDescriptor(\.sortOrder, order: .reverse)])
            let lastSort = (try? context.fetch(descriptor).first?.sortOrder) ?? -1
            let envelope = Envelope(
                name: trimmed,
                budgetedAmount: budget,
                colorHex: colorHex,
                icon: icon,
                sortOrder: lastSort + 1
            )
            context.insert(envelope)
        case let .edit(envelope):
            envelope.name = trimmed
            envelope.budgetedAmount = budget
            envelope.colorHex = colorHex
            envelope.icon = icon
        }
        Haptics.success()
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
            VStack(spacing: Theme.Spacing.lg) {
                Text(currencyCode)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                AmountTextField(
                    amount: $working,
                    tint: Theme.primary,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: currencyCode)
                )
                .padding(.horizontal, Theme.Spacing.md)
                Spacer(minLength: 0)
            }
            .padding(.top, Theme.Spacing.lg)
            .navigationTitle("Monthly budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        amount = working
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear { working = amount }
        }
        .presentationDetents([.medium])
    }
}
