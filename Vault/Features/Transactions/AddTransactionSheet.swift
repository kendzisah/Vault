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

    @FocusState private var noteFocused: Bool

    var body: some View {
        NavigationStack {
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
                AmountTextField(
                    amount: $amount,
                    tint: isIncome ? Theme.success : Theme.primary,
                    maxDecimals: CurrencyFormatter.decimalDigits(for: settings.currencyCode)
                )
                .padding(.horizontal, Theme.Spacing.md)
                primaryCTA
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.background)
            }
            .navigationTitle("New entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!canSave)
                        .fontWeight(.semibold)
                }
            }
            .background(Theme.background)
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
        VStack(spacing: 4) {
            Text(modeSubline)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Text(displayAmount)
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(isIncome ? Theme.success : Theme.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .frame(maxWidth: .infinity)
    }

    private var noteField: some View {
        HStack {
            Image(systemName: "pencil")
                .foregroundStyle(Theme.textSecondary)
            TextField(isIncome ? "Source (optional)" : "Note — e.g. Whole Foods", text: $note)
                .focused($noteFocused)
                .submitLabel(.done)
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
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
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
            }
            .buttonStyle(.plain)

            if showingDatePicker {
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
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
            ZStack {
                Circle().fill(color).frame(width: 36, height: 36)
                Image(systemName: envelope.icon).foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Adding to \(envelope.name)")
                    .font(.subheadline.weight(.medium))
                if envelope.budgetedAmount > 0 {
                    ProgressView(value: fraction)
                        .progressViewStyle(.linear)
                        .tint(color)
                }
            }
            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
        .padding(.horizontal, Theme.Spacing.md)
    }

    private func suggestionBanner(for tx: Transaction) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "wand.and.stars")
                .foregroundStyle(Theme.primary)
            VStack(alignment: .leading, spacing: 2) {
                Text("From last time")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                Text("\(tx.note) · " + CurrencyFormatter.format(tx.amount, code: settings.currencyCode))
                    .font(.subheadline)
            }
            Spacer()
            Button("Use") {
                amount = tx.amount
                if !isIncome, let envelope = tx.envelope { selectedEnvelope = envelope }
                if note.isEmpty { note = tx.note }
                bannerDismissed = true
                Haptics.tap(.light)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.primary)
            .controlSize(.small)
            Button {
                bannerDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityLabel("Dismiss suggestion")
        }
        .padding(Theme.Spacing.md)
        .background(Theme.primaryLight, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
        .padding(.horizontal, Theme.Spacing.md)
    }

    private var primaryCTA: some View {
        Button(action: save) {
            Text(isIncome ? "Add income" : "Add transaction")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(
                    canSave ? (isIncome ? Theme.success : Theme.primary) : Theme.textSecondary,
                    in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius)
                )
        }
        .buttonStyle(.plain)
        .disabled(!canSave)
    }

    // MARK: - Derived state

    private var canSave: Bool {
        amount > 0 && (isIncome || selectedEnvelope != nil)
    }

    private var modeSubline: String {
        isIncome ? "Incoming money" : "Outgoing money"
    }

    private var displayAmount: String {
        let formatted = CurrencyFormatter.format(amount, code: settings.currencyCode)
        return isIncome ? "+\(formatted)" : formatted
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
