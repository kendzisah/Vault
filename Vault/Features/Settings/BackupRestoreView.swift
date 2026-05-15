import SwiftUI
import SwiftData

// §12.7 Data section. Real export/import wired in Phase G.
struct BackupRestoreView: View {

    @Environment(\.modelContext) private var context
    @Environment(AppSettings.self) private var settings

    @State private var showingExport = false
    @State private var showingImport = false
    @State private var exportError: String?
    @State private var importError: String?
    @State private var importConfirmation: URL?
    @State private var exportedURL: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Data")
                .font(.caption2.weight(.semibold))
                .tracking(1.2)
                .textCase(.uppercase)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                Button { exportBackup() } label: {
                    backupRow(icon: "arrow.up.doc.fill",
                              title: "Export backup",
                              subtitle: "Encrypted .vaultbackup file",
                              tint: Theme.Aurora.emerald)
                }
                .buttonStyle(.plain)

                divider

                Button { showingImport = true } label: {
                    backupRow(icon: "arrow.down.doc.fill",
                              title: "Import backup",
                              subtitle: "Restore from .vaultbackup",
                              tint: Theme.Aurora.violet)
                }
                .buttonStyle(.plain)

                divider

                HStack {
                    Text("Last backup")
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text(lastBackupString)
                        .foregroundStyle(Theme.textSecondary)
                        .font(.subheadline.monospacedDigit())
                }
                .padding(Theme.Spacing.md)
            }
            .glassCard(padding: 0)
        }
        .alert("Export failed", isPresented: errorBinding($exportError)) {
            Button("OK", role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "")
        }
        .alert("Import failed", isPresented: errorBinding($importError)) {
            Button("OK", role: .cancel) { importError = nil }
        } message: {
            Text(importError ?? "")
        }
        .sheet(isPresented: $showingExport) {
            if let url = exportedURL {
                ShareSheet(activityItems: [url])
            }
        }
        .fileImporter(
            isPresented: $showingImport,
            allowedContentTypes: BackupManager.contentTypes,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case let .success(urls):
                if let url = urls.first { importConfirmation = url }
            case let .failure(error):
                importError = error.localizedDescription
            }
        }
        .alert("Import will replace your current data.",
               isPresented: importConfirmationBinding) {
            Button("Cancel", role: .cancel) { importConfirmation = nil }
            Button("Replace", role: .destructive) {
                if let url = importConfirmation {
                    importBackup(url: url)
                }
                importConfirmation = nil
            }
        } message: {
            Text("This can't be undone.")
        }
    }

    private func backupRow(icon: String, title: String, subtitle: String, tint: Color) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: [tint.opacity(0.35), tint.opacity(0.15)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 36, height: 36)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.white.opacity(0.18), lineWidth: 0.5)
                    )
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundStyle(Theme.textPrimary)
                    .font(.body.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(Theme.Spacing.md)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 0.5)
            .padding(.leading, Theme.Spacing.md)
    }

    private var lastBackupString: String {
        guard let date = settings.lastBackup else { return "Never" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMM d, yyyy 'at' h:mm a")
        return f.string(from: date)
    }

    private func exportBackup() {
        do {
            let url = try BackupManager.export(context: context, settings: settings)
            exportedURL = url
            settings.lastBackup = .now
            showingExport = true
        } catch {
            exportError = error.localizedDescription
        }
    }

    private func importBackup(url: URL) {
        do {
            try BackupManager.import_(url: url, context: context, settings: settings)
            Haptics.success()
        } catch BackupError.decryptionFailed {
            importError = "This backup was made on a different device and can't be opened here. Vault uses on-device encryption keys."
        } catch {
            importError = error.localizedDescription
        }
    }

    // MARK: - Bindings

    private func errorBinding(_ binding: Binding<String?>) -> Binding<Bool> {
        Binding(
            get: { binding.wrappedValue != nil },
            set: { if !$0 { binding.wrappedValue = nil } }
        )
    }

    private var importConfirmationBinding: Binding<Bool> {
        Binding(
            get: { importConfirmation != nil },
            set: { if !$0 { importConfirmation = nil } }
        )
    }
}

// UIKit bridge for UIActivityViewController.
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
