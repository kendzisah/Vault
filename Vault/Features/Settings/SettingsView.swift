import SwiftUI
import SafariServices

// §12.7 — settings.
struct SettingsView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase

    @State private var showingIncome = false
    @State private var showingPrivacy = false

    var body: some View {
        NavigationStack {
            List {
                Section("Budget") {
                    Button {
                        showingIncome = true
                    } label: {
                        HStack {
                            Text("Monthly income")
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    NavigationLink {
                        CurrencyPickerView()
                    } label: {
                        HStack {
                            Text("Currency")
                            Spacer()
                            Text(settings.currencyCode)
                                .font(.body.monospaced())
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                BackupRestoreView()

                Section("Privacy") {
                    privacyRow("Data stored", value: "On this device only")
                    privacyRow("Network access", value: "None")
                    privacyRow("Third-party SDKs", value: "Zero")
                    privacyRow("Analytics", value: "Not collected")
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.shortVersion)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Button("Restore purchase") {
                        Task { await purchase.restore(into: settings) }
                    }
                    Button("Privacy Policy") {
                        showingPrivacy = true
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingIncome) {
                MonthlyIncomeSheet()
            }
            .sheet(isPresented: $showingPrivacy) {
                SafariView(url: Links.privacyPolicy)
                    .ignoresSafeArea()
            }
        }
    }

    private func privacyRow(_ label: String, value: String) -> some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.success)
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

extension Bundle {
    var shortVersion: String {
        (infoDictionary?["CFBundleShortVersionString"] as? String) ?? "—"
    }
}

// SFSafariViewController bridge — opens the privacy policy in a separate
// process per §5.2 (the URL is the only one allowlisted in the entire codebase).
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
