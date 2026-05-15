import SwiftUI
import SwiftData

// §12.3 — manage envelopes (order, edit, archive). Custom ScrollView + glass
// cards so the aurora backdrop shows through; `.insetGrouped` sections were
// opaque and blocked it entirely.
struct EnvelopeListView: View {

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings

    @Query(sort: [SortDescriptor(\Envelope.sortOrder)])
    private var envelopes: [Envelope]

    @State private var showingNew = false
    @State private var editing: Envelope?
    @State private var showArchived = false
    @State private var confirmingArchive: Envelope?

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackdrop().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                        headerBlock

                    if !activeEnvelopes.isEmpty {
                        activeSection
                    }

                    if !archivedEnvelopes.isEmpty {
                        archivedSection
                    }

                    addNewButton

                    Text("Long-press a row to edit or archive.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, 140)
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Envelopes")
            .navigationDestination(for: Envelope.self) { envelope in
                EnvelopeDetailView(envelope: envelope)
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNew = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
            .sheet(isPresented: $showingNew) {
                AddEnvelopeSheet(mode: .new)
            }
            .sheet(item: $editing) { envelope in
                AddEnvelopeSheet(mode: .edit(envelope))
            }
            .alert("Archive envelope?",
                   isPresented: archiveBinding,
                   presenting: confirmingArchive) { envelope in
                Button("Cancel", role: .cancel) { confirmingArchive = nil }
                Button("Archive", role: .destructive) {
                    archive(envelope)
                    confirmingArchive = nil
                }
            } message: { envelope in
                Text("\(envelope.name) won't appear on the dashboard. You can restore it any time.")
            }
            }
        }
    }

    // MARK: - Sections

    private var headerBlock: some View {
        Text("\(activeEnvelopes.count) envelopes · " +
             CurrencyFormatter.format(totalBudgeted, code: settings.currencyCode) +
             " / month equivalent")
            .font(.subheadline)
            .foregroundStyle(Theme.textSecondary)
            .padding(.horizontal, 4)
    }

    private var activeSection: some View {
        VStack(spacing: 0) {
            ForEach(Array(activeEnvelopes.enumerated()), id: \.element.id) { idx, envelope in
                NavigationLink(value: envelope) {
                    row(for: envelope)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button {
                        editing = envelope
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        confirmingArchive = envelope
                    } label: {
                        Label("Archive", systemImage: "archivebox")
                    }
                }
                if idx < activeEnvelopes.count - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 0.5)
                        .padding(.leading, Theme.Spacing.md + 40 + Theme.Spacing.md)
                }
            }
        }
        .glassCard(padding: 0)
    }

    private var archivedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showArchived.toggle() }
                Haptics.tap(.light)
            } label: {
                HStack {
                    Text("Archived (\(archivedEnvelopes.count))")
                        .font(.caption2.weight(.semibold))
                        .tracking(1.2)
                        .textCase(.uppercase)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Image(systemName: showArchived ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                }
                .padding(.horizontal, 4)
            }
            .buttonStyle(.plain)

            if showArchived {
                VStack(spacing: 0) {
                    ForEach(Array(archivedEnvelopes.enumerated()), id: \.element.id) { idx, envelope in
                        HStack(spacing: Theme.Spacing.md) {
                            archiveRow(for: envelope)
                            Spacer()
                            Button("Restore") { restore(envelope) }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.Aurora.violet)
                                .buttonStyle(.plain)
                        }
                        .padding(Theme.Spacing.md)
                        if idx < archivedEnvelopes.count - 1 {
                            Rectangle()
                                .fill(Color.white.opacity(0.06))
                                .frame(height: 0.5)
                                .padding(.leading, Theme.Spacing.md + 24 + Theme.Spacing.sm)
                        }
                    }
                }
                .glassCard(padding: 0)
                .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
            }
        }
    }

    private var addNewButton: some View {
        Button {
            showingNew = true
            Haptics.tap(.medium)
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(Theme.Aurora.violet)
                Text("Add new envelope")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [Theme.Aurora.violet.opacity(0.7), Theme.Aurora.magenta.opacity(0.5)],
                                       startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 1.2, dash: [6, 5])
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Rows

    private func row(for envelope: Envelope) -> some View {
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return HStack(spacing: Theme.Spacing.md) {
            EnvelopeBadge(symbol: envelope.icon, tint: color, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(envelope.name)
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(CurrencyFormatter.format(envelope.budgetedAmount, code: settings.currencyCode) + " " + envelope.cycle.perPeriodSuffix)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(Theme.Spacing.md)
        .contentShape(Rectangle())
    }

    private func archiveRow(for envelope: Envelope) -> some View {
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return HStack(spacing: Theme.Spacing.sm) {
            Circle()
                .fill(LinearGradient(colors: [color, color.opacity(0.6)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 24, height: 24)
                .overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 0.5))
            Text(envelope.name)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
        }
    }

    // MARK: - Derived state

    private var activeEnvelopes: [Envelope] {
        envelopes.filter { !$0.isArchived }
    }

    private var archivedEnvelopes: [Envelope] {
        envelopes.filter { $0.isArchived }
    }

    private var totalBudgeted: Double {
        // Normalized monthly equivalent across mixed cycles.
        activeEnvelopes.reduce(0) { $0 + $1.monthlyBudgetEquivalent }
    }

    private var archiveBinding: Binding<Bool> {
        Binding(
            get: { confirmingArchive != nil },
            set: { if !$0 { confirmingArchive = nil } }
        )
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
}
