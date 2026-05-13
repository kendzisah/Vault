import SwiftUI
import SafariServices
import LocalAuthentication
import StoreKit
import UIKit

// §12.7 — settings.
struct SettingsView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase

    @State private var showingIncome = false
    @State private var showingPrivacy = false
    @State private var biometryCapable = true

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

                Section("Notifications") {
                    notificationsSection
                }

                Section("App lock") {
                    appLockSection
                }

                BackupRestoreView()

                Section("Privacy") {
                    privacyRow("Data stored", value: "On this device only")
                    privacyRow("Network access", value: "None")
                    privacyRow("Third-party SDKs", value: "Zero")
                    privacyRow("Analytics", value: "Not collected")
                }

                Section(OnboardingCopy.helpUsImproveTitle) {
                    helpUsImproveSection
                }

                if purchase.hasActiveSubscription {
                    Section("Subscription") {
                        Button {
                            Task { await openManageSubscriptions() }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(OnboardingCopy.manageSubscriptionLabel)
                                    .foregroundStyle(Theme.textPrimary)
                                Text(OnboardingCopy.manageSubscriptionHint)
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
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
            .onAppear { detectBiometry() }
            .task { await purchase.refreshEntitlement(into: settings) }
        }
    }

    @ViewBuilder
    private var notificationsSection: some View {
        @Bindable var bound = settings
        Toggle(OnboardingCopy.notifDailyToggle, isOn: $bound.notifDailyReminderEnabled)
            .tint(Theme.primary)
            .onChange(of: bound.notifDailyReminderEnabled) { _, isOn in
                Task {
                    if isOn {
                        _ = await NotificationScheduler.shared.requestAuthorizationIfNeeded()
                        NotificationScheduler.shared.scheduleDailyReminder(at: settings.notifDailyReminderHour)
                    } else {
                        NotificationScheduler.shared.cancelDailyReminder()
                    }
                }
            }
        if settings.notifDailyReminderEnabled {
            HStack {
                Text("Reminder time")
                Spacer()
                Picker("Hour", selection: $bound.notifDailyReminderHour) {
                    ForEach(0..<24, id: \.self) { h in
                        Text(formatHour(h)).tag(h)
                    }
                }
                .pickerStyle(.menu)
                .tint(Theme.primary)
                .onChange(of: bound.notifDailyReminderHour) { _, hour in
                    NotificationScheduler.shared.scheduleDailyReminder(at: hour)
                }
            }
        }
        Toggle(OnboardingCopy.notifLowBalanceToggle, isOn: $bound.notifLowBalanceEnabled)
            .tint(Theme.primary)
        Toggle(OnboardingCopy.notifEndOfPeriodToggle, isOn: $bound.notifEndOfPeriodEnabled)
            .tint(Theme.primary)
    }

    @ViewBuilder
    private var appLockSection: some View {
        @Bindable var bound = settings
        Toggle(isOn: $bound.appLockEnabled) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "faceid")
                    .foregroundStyle(Theme.primary)
                Text(OnboardingCopy.faceIDToggle)
            }
        }
        .tint(Theme.primary)
        .disabled(!biometryCapable)
        if !biometryCapable {
            Text(OnboardingCopy.faceIDUnavailable)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    @ViewBuilder
    private var helpUsImproveSection: some View {
        Text(OnboardingCopy.helpUsImproveBody)
            .font(.footnote)
            .foregroundStyle(Theme.textSecondary)
        HStack {
            Text("Survey answer")
            Spacer()
            Text(settings.attributionSource ?? "—")
                .foregroundStyle(Theme.textSecondary)
        }
        HStack {
            Text("ASA token")
            Spacer()
            Text(settings.asaAttributionToken == nil ? "Not captured" : "Captured")
                .foregroundStyle(Theme.textSecondary)
        }
        Button {
            if let url = AttributionService.shared.composeAttributionEmail(settings: settings) {
                UIApplication.shared.open(url)
            }
        } label: {
            Text(OnboardingCopy.helpUsImproveSendCTA)
        }
    }

    private func detectBiometry() {
        let ctx = LAContext()
        var error: NSError?
        biometryCapable = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    @MainActor
    private func openManageSubscriptions() async {
        // §11 — Apple-native "Customer Center" equivalent. Opens iOS's manage
        // subscription sheet inline.
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
        guard let scene else { return }
        do {
            try await AppStore.showManageSubscriptions(in: scene)
        } catch {
            // User can also reach this from iOS Settings; nothing to do here.
        }
    }

    private func formatHour(_ hour: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        components.minute = 0
        let date = Calendar.current.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        return formatter.string(from: date)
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
