import SwiftUI
import SwiftData

// §12.5 — the most-frequent screen. Target: <10s entry.
struct AddTransactionSheet: View {

    let prefilledEnvelope: Envelope?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings

    @Query(filter: #Predicate<Envelope> { !$0.isArchived },
           sort: [SortDescriptor(\Envelope.sortOrder)])
    private var envelopes: [Envelope]

    @Query(sort: [SortDescriptor(\Transaction.date, order: .reverse)])
    private var allTransactions: [Transaction]

    @State private var amount: Double = 0
    @State private var note: String = ""
    @State private var date: Date = .now
    @State private var isIncome: Bool = false
    @State private var selectedEnvelope: Envelope?
    @State private var showingDatePicker = false
    @State private var bannerDismissed = false

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackdrop().ignoresSafeArea()
                VStack(spacing: 0) {
                    modeSwitch
                    ScrollView {
                        VStack(spacing: Theme.Spacing.md) {
                            amountSection
                            if let suggestion = matchingSuggestion {
                                suggestionBanner(for: suggestion)
                            }
                            noteField
                            if !isIncome {
                                EnvelopeChipStrip(envelopes: envelopes, selection: $selectedEnvelope)
                            }
                            dateRow
                            if let envelope = selectedEnvelope, !isIncome {
                                addingToCard(envelope: envelope)
                            }
                        }
                        .padding(.vertical, Theme.Spacing.md)
                    }
                    .scrollContentBackground(.hidden)
                    primaryCTA
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, Theme.Spacing.sm)
                }
            }
            .navigationTitle("New entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textPrimary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!canSave)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Aurora.violet)
                }
            }
            .onAppear(perform: prefill)
            .onChange(of: note) { _, newValue in
                if newValue.isEmpty { bannerDismissed = false }
            }
            .onChange(of: isIncome) { _, _ in
                if isIncome { selectedEnvelope = nil }
                else if selectedEnvelope == nil { selectedEnvelope = mruEnvelope }
            }
        }
        .interactiveDismissDisabled(amount > 0 || !note.isEmpty)
    }

    // MARK: - Sections

    private var modeSwitch: some View {
        Picker("", selection: $isIncome) {
            Text("Expense").tag(false)
            Text("Income").tag(true)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.top, Theme.Spacing.sm)
    }

    private var amountSection: some View {
        VStack(spacing: 6) {
            Text(modeSubline)
                .font(.caption2.weight(.semibold))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(Theme.textSecondary)
            AmountField(
                amount: $amount,
                tint: isIncome ? Theme.success : Theme.Aurora.violet,
                maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode),
                currencyCode: settings.currencyCode,
                autofocus: true,
                prefix: isIncome ? "+" : ""
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Spacing.md)
    }

    private var noteField: some View {
        HStack {
            Image(systemName: "pencil")
                .foregroundStyle(Theme.textSecondary)
            TextField(isIncome ? "Source (optional)" : "Note — e.g. Whole Foods", text: $note)
                .submitLabel(.done)
                .foregroundStyle(Theme.textPrimary)
        }
        .glassCard(cornerRadius: Theme.Shape.buttonRadius, padding: Theme.Spacing.md)
        .padding(.horizontal, Theme.Spacing.md)
    }

    private var dateRow: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation { showingDatePicker.toggle() }
                Haptics.tap(.light)
            } label: {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundStyle(Theme.textSecondary)
                    Text(formattedDate)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Image(systemName: showingDatePicker ? "chevron.up" : "chevron.down")
                        .foregroundStyle(Theme.textSecondary)
                }
                .glassCard(cornerRadius: Theme.Shape.buttonRadius, padding: Theme.Spacing.md)
            }
            .buttonStyle(.plain)

            if showingDatePicker {
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .tint(Theme.Aurora.violet)
                    .padding(.top, Theme.Spacing.sm)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
    }

    private func addingToCard(envelope: Envelope) -> some View {
        let interval = MonthRange.current.interval
        let projected = envelope.spent(in: interval) + amount
        let fraction = envelope.budgetedAmount > 0
            ? min(projected / envelope.budgetedAmount, 1.0)
            : 0
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return HStack(spacing: Theme.Spacing.md) {
            EnvelopeBadge(symbol: envelope.icon, tint: color, size: 40)
            VStack(alignment: .leading, spacing: 6) {
                Text("Adding to \(envelope.name)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if envelope.budgetedAmount > 0 {
                    AuroraProgressBar(value: fraction, tint: color, height: 6)
                }
            }
            Spacer()
        }
        .glassCard()
        .padding(.horizontal, Theme.Spacing.md)
    }

    private func suggestionBanner(for tx: Transaction) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "wand.and.stars")
                .foregroundStyle(Theme.Aurora.violet)
            VStack(alignment: .leading, spacing: 2) {
                Text("From last time")
                    .font(.caption.weight(.semibold))
                    .tracking(0.5)
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.textSecondary)
                Text("\(tx.note) · " + CurrencyFormatter.format(tx.amount, code: settings.currencyCode))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
            Spacer()
            Button("Use") {
                amount = tx.amount
                if !isIncome, let envelope = tx.envelope { selectedEnvelope = envelope }
                if note.isEmpty { note = tx.note }
                bannerDismissed = true
                Haptics.tap(.light)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule().fill(Theme.Gradient.auroraButton)
                    .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.6))
            )
            .buttonStyle(.plain)
            Button {
                bannerDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityLabel("Dismiss suggestion")
        }
        .glassCard()
        .padding(.horizontal, Theme.Spacing.md)
    }

    private var primaryCTA: some View {
        PrimaryActionButton(action: save, isEnabled: canSave) {
            Text(isIncome ? "Add income" : "Add transaction")
        }
    }

    // MARK: - Derived state

    private var canSave: Bool {
        amount > 0 && (isIncome || selectedEnvelope != nil)
    }

    private var modeSubline: String {
        isIncome ? "Incoming money" : "Outgoing money"
    }

    private var formattedDate: String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMM d, yyyy")
        return f.string(from: date)
    }

    // §13.2 — MRU envelope is the envelope used in the most recent expense tx.
    private var mruEnvelope: Envelope? {
        let lastExpense = allTransactions.first(where: { !$0.isIncome })
        return lastExpense?.envelope ?? envelopes.first
    }

    // §13.1 — find the most recent transaction whose note contains the typed string.
    private var matchingSuggestion: Transaction? {
        guard !bannerDismissed else { return nil }
        let trimmed = note.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 2 else { return nil }
        return allTransactions.first { tx in
            tx.isIncome == isIncome &&
            tx.note.range(of: trimmed, options: .caseInsensitive) != nil
        }
    }

    // MARK: - Actions

    private func prefill() {
        if let prefilled = prefilledEnvelope {
            selectedEnvelope = prefilled
        } else if !isIncome {
            selectedEnvelope = mruEnvelope
        }
    }

    private func save() {
        guard canSave else { return }
        let tx = Transaction(
            amount: amount,
            note: note,
            date: date,
            isIncome: isIncome,
            envelope: isIncome ? nil : selectedEnvelope
        )
        context.insert(tx)
        Haptics.transactionSaved()
        WidgetSnapshotWriter.write(context: context, settings: settings)
        if !isIncome, let envelope = selectedEnvelope {
            NotificationScheduler.shared.evaluateLowBalanceTriggers(
                for: [envelope],
                settings: settings
            )
        }
        dismiss()
    }
}
