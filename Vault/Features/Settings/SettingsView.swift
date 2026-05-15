import SwiftUI
import SafariServices
import LocalAuthentication
import StoreKit
import UIKit

// §12.7 — settings, refreshed as glass-card sections over the aurora backdrop.
struct SettingsView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase

    @State private var showingIncome = false
    @State private var showingPrivacy = false
    @State private var biometryCapable = true

    @State private var feedbackText: String = ""
    @State private var feedbackSubmitting: Bool = false
    @State private var feedbackResult: FeedbackResult?
    @FocusState private var feedbackFocused: Bool

    private enum FeedbackResult: Equatable {
        case success
        case failure(String)
    }

    private static let feedbackEndpoint = URL(string: "https://formspree.io/f/xkoylpyj")!

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackdrop().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                        section("Budget") {
                        VStack(spacing: 0) {
                            navRow(label: "Monthly income", trailing: nil) {
                                showingIncome = true
                            }
                            divider
                            NavigationLink {
                                CurrencyPickerView()
                            } label: {
                                rowContent(label: "Currency", trailing: settings.currencyCode)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    section("Notifications") {
                        notificationsSection
                    }

                    section("App lock") {
                        appLockSection
                    }

                    BackupRestoreView()

                    section("Privacy") {
                        VStack(spacing: 0) {
                            privacyRow("Budget data", value: "Stays on this device")
                            divider
                            privacyRow("Backups", value: "Encrypted, you own them")
                            divider
                            privacyRow("Bank credentials", value: "Never asked for")
                        }
                    }

                    section(OnboardingCopy.helpUsImproveTitle) {
                        helpUsImproveSection
                    }

                    if purchase.hasActiveSubscription {
                        section("Subscription") {
                            Button {
                                Task { await openManageSubscriptions() }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(OnboardingCopy.manageSubscriptionLabel)
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.body.weight(.medium))
                                    Text(OnboardingCopy.manageSubscriptionHint)
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    section("About") {
                        VStack(spacing: 0) {
                            rowContent(label: "Version", trailing: Bundle.main.shortVersion)
                            divider
                            Button {
                                Task { await purchase.restore(into: settings) }
                            } label: {
                                rowContent(label: "Restore purchase", trailing: nil, accent: Theme.Aurora.violet)
                            }
                            .buttonStyle(.plain)
                            divider
                            Button {
                                showingPrivacy = true
                            } label: {
                                rowContent(label: "Privacy Policy", trailing: nil, accent: Theme.Aurora.violet)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, 110)
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Settings")
            .toolbarBackground(.hidden, for: .navigationBar)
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
    }

    // MARK: - Section builder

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

    // MARK: - Row helpers

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 0.5)
            .padding(.leading, Theme.Spacing.md)
    }

    @ViewBuilder
    private func navRow(label: String, trailing: String?, accent: Color = Theme.textPrimary, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowContent(label: label, trailing: trailing, accent: accent, chevron: true)
        }
        .buttonStyle(.plain)
    }

    private func rowContent(label: String, trailing: String?, accent: Color = Theme.textPrimary, chevron: Bool = false) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(accent)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.body.monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
            }
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(Theme.Spacing.md)
    }

    // MARK: - Sections

    @ViewBuilder
    private var notificationsSection: some View {
        @Bindable var bound = settings
        VStack(spacing: 0) {
            Toggle(OnboardingCopy.notifDailyToggle, isOn: $bound.notifDailyReminderEnabled)
                .tint(Theme.Aurora.violet)
                .foregroundStyle(Theme.textPrimary)
                .padding(Theme.Spacing.md)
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
                divider
                HStack {
                    Text("Reminder time")
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Picker("Hour", selection: $bound.notifDailyReminderHour) {
                        ForEach(0..<24, id: \.self) { h in
                            Text(formatHour(h)).tag(h)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Theme.Aurora.violet)
                    .onChange(of: bound.notifDailyReminderHour) { _, hour in
                        NotificationScheduler.shared.scheduleDailyReminder(at: hour)
                    }
                }
                .padding(Theme.Spacing.md)
            }
            divider
            Toggle(OnboardingCopy.notifLowBalanceToggle, isOn: $bound.notifLowBalanceEnabled)
                .tint(Theme.Aurora.violet)
                .foregroundStyle(Theme.textPrimary)
                .padding(Theme.Spacing.md)
            divider
            Toggle(OnboardingCopy.notifEndOfPeriodToggle, isOn: $bound.notifEndOfPeriodEnabled)
                .tint(Theme.Aurora.violet)
                .foregroundStyle(Theme.textPrimary)
                .padding(Theme.Spacing.md)
        }
    }

    @ViewBuilder
    private var appLockSection: some View {
        @Bindable var bound = settings
        VStack(spacing: 0) {
            Toggle(isOn: $bound.appLockEnabled) {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "faceid")
                        .foregroundStyle(Theme.Aurora.violet)
                    Text(OnboardingCopy.faceIDToggle)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            .tint(Theme.Aurora.violet)
            .disabled(!biometryCapable)
            .padding(Theme.Spacing.md)
            if !biometryCapable {
                divider
                Text(OnboardingCopy.faceIDUnavailable)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(Theme.Spacing.md)
            }
        }
    }

    @ViewBuilder
    private var helpUsImproveSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Have a bug to report or an idea for Vault? We read every message.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .padding(Theme.Spacing.md)
            divider
            ZStack(alignment: .topLeading) {
                TextEditor(text: $feedbackText)
                    .focused($feedbackFocused)
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(Theme.textPrimary)
                    .frame(minHeight: 120)
                    .padding(.horizontal, Theme.Spacing.md - 4)
                    .padding(.vertical, Theme.Spacing.sm)
                if feedbackText.isEmpty {
                    Text("Tell us what's on your mind…")
                        .foregroundStyle(Theme.textTertiary)
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.top, Theme.Spacing.md)
                        .allowsHitTesting(false)
                }
            }
            divider
            Button {
                feedbackFocused = false
                Task { await submitFeedback() }
            } label: {
                HStack(spacing: Theme.Spacing.sm) {
                    if feedbackSubmitting {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(Theme.Aurora.violet)
                    }
                    Text(feedbackSubmitting ? "Sending…" : "Send feedback")
                        .foregroundStyle(feedbackSubmittable ? Theme.Aurora.violet : Theme.textTertiary)
                    Spacer()
                }
                .padding(Theme.Spacing.md)
            }
            .buttonStyle(.plain)
            .disabled(!feedbackSubmittable || feedbackSubmitting)

            if let result = feedbackResult {
                divider
                Text(resultMessage(for: result))
                    .font(.footnote)
                    .foregroundStyle(resultColor(for: result))
                    .padding(Theme.Spacing.md)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { feedbackFocused = false }
                    .foregroundStyle(Theme.Aurora.violet)
            }
        }
    }

    private var feedbackSubmittable: Bool {
        !feedbackText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func resultMessage(for result: FeedbackResult) -> String {
        switch result {
        case .success: return "Thanks — your feedback was sent."
        case .failure(let detail): return detail
        }
    }

    private func resultColor(for result: FeedbackResult) -> Color {
        switch result {
        case .success: return Theme.success
        case .failure: return Theme.danger
        }
    }

    private func submitFeedback() async {
        let trimmed = feedbackText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !feedbackSubmitting else { return }
        feedbackSubmitting = true
        feedbackResult = nil
        defer { feedbackSubmitting = false }

        var request = URLRequest(url: Self.feedbackEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let payload: [String: String] = [
            "message": trimmed,
            "appVersion": Bundle.main.shortVersion
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if (200..<300).contains(status) {
                feedbackResult = .success
                feedbackText = ""
            } else {
                feedbackResult = .failure("Couldn't send (status \(status)). Please try again.")
            }
        } catch {
            feedbackResult = .failure(error.localizedDescription)
        }
    }

    private func detectBiometry() {
        let ctx = LAContext()
        var error: NSError?
        biometryCapable = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    @MainActor
    private func openManageSubscriptions() async {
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
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Text(value)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(Theme.Spacing.md)
    }
}

extension Bundle {
    var shortVersion: String {
        (infoDictionary?["CFBundleShortVersionString"] as? String) ?? "—"
    }
}

// SFSafariViewController bridge.
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
