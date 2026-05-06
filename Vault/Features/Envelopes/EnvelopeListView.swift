import SwiftUI
import SwiftData

// §12.3 — manage envelopes (order, edit, archive). Status not shown here; this
// view is about config, not state.
struct EnvelopeListView: View {

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings

    @Query(sort: [SortDescriptor(\Envelope.sortOrder)])
    private var envelopes: [Envelope]

    @State private var showingNew = false
    @State private var editing: Envelope?
    @State private var showArchived = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(activeEnvelopes) { envelope in
                        NavigationLink(value: envelope) {
                            row(for: envelope)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                archive(envelope)
                            } label: {
                                Label("Archive", systemImage: "archivebox")
                            }
                            .tint(Theme.warning)
                        }
                        .contextMenu {
                            Button("Edit") { editing = envelope }
                            Button("Archive", role: .destructive) { archive(envelope) }
                        }
                    }
                    .onMove(perform: move)
                } header: {
                    headerSubtitle
                } footer: {
                    Text("Swipe a row to archive. Long-press to edit.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }

                if !archivedEnvelopes.isEmpty {
                    Section {
                        DisclosureGroup(isExpanded: $showArchived) {
                            ForEach(archivedEnvelopes) { envelope in
                                HStack {
                                    archiveRow(for: envelope)
                                    Spacer()
                                    Button("Restore") { restore(envelope) }
                                        .buttonStyle(.borderless)
                                }
                            }
                        } label: {
                            Text("Archived (\(archivedEnvelopes.count))")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                Section {
                    Button {
                        showingNew = true
                    } label: {
                        Label("Add new envelope", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Theme.Spacing.sm)
                    }
                    .listRowBackground(Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous)
                            .strokeBorder(Theme.primary.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
                            .padding(.vertical, 2)
                    )
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Envelopes")
            .navigationDestination(for: Envelope.self) { envelope in
                EnvelopeDetailView(envelope: envelope)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNew = true
                    } label: {
                        Label("New", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
            }
            .sheet(isPresented: $showingNew) {
                AddEnvelopeSheet(mode: .new)
            }
            .sheet(item: $editing) { envelope in
                AddEnvelopeSheet(mode: .edit(envelope))
            }
        }
    }

    // MARK: - Rows

    private func row(for envelope: Envelope) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Color(hexString: envelope.colorHex) ?? Theme.primary)
                    .frame(width: 40, height: 40)
                Image(systemName: envelope.icon)
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(envelope.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(CurrencyFormatter.format(envelope.budgetedAmount, code: settings.currencyCode) + " / month")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 4)
    }

    private func archiveRow(for envelope: Envelope) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Circle()
                .fill(Color(hexString: envelope.colorHex) ?? Theme.primary)
                .frame(width: 24, height: 24)
            Text(envelope.name)
                .font(.subheadline)
        }
    }

    // MARK: - Header

    private var headerSubtitle: some View {
        Text("\(activeEnvelopes.count) envelopes · " +
             CurrencyFormatter.format(totalBudgeted, code: settings.currencyCode) +
             " budgeted this month")
            .textCase(nil)
            .font(.subheadline)
            .foregroundStyle(Theme.textSecondary)
    }

    private var activeEnvelopes: [Envelope] {
        envelopes.filter { !$0.isArchived }
    }

    private var archivedEnvelopes: [Envelope] {
        envelopes.filter { $0.isArchived }
    }

    private var totalBudgeted: Double {
        activeEnvelopes.reduce(0) { $0 + $1.budgetedAmount }
    }

    // MARK: - Actions

    private func archive(_ envelope: Envelope) {
        envelope.isArchived = true
        Haptics.warning()
    }

    private func restore(_ envelope: Envelope) {
        envelope.isArchived = false
        Haptics.tap(.light)
    }

    private func move(from source: IndexSet, to destination: Int) {
        var current = activeEnvelopes
        current.move(fromOffsets: source, toOffset: destination)
        for (index, envelope) in current.enumerated() {
            envelope.sortOrder = index
        }
    }
}
