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
        Section("Data") {
            Button {
                exportBackup()
            } label: {
                Label {
                    VStack(alignment: .leading) {
                        Text("Export Backup")
                            .foregroundStyle(Theme.textPrimary)
                        Text("Encrypted .vaultbackup file")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                } icon: {
                    Image(systemName: "arrow.up.doc")
                }
            }

            Button {
                showingImport = true
            } label: {
                Label {
                    VStack(alignment: .leading) {
                        Text("Import Backup")
                            .foregroundStyle(Theme.textPrimary)
                        Text("Restore from .vaultbackup")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                } icon: {
                    Image(systemName: "arrow.down.doc")
                }
            }

            HStack {
                Text("Last backup")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(lastBackupString)
                    .foregroundStyle(Theme.textSecondary)
                    .font(.subheadline.monospacedDigit())
            }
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
