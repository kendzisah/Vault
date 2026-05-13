import SwiftUI
import UserNotifications
import UIKit

// §5.9 — opt in to local notifications. Defaults ON per spec §17 q2.
struct NotificationsOptInView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator

    @State private var systemAuthorized = true

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.notifTitle,
            subtitle: OnboardingCopy.notifSubtitle,
            totalSteps: 6,
            currentStep: 5,
            canGoBack: coordinator.canGoBack(),
            onBack: { coordinator.back() },
            onSkip: { coordinator.skip() },
            primaryTitle: "Continue",
            primaryEnabled: true,
            onPrimary: { applyAndAdvance() }
        ) {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                NotificationsControls(showsTimePicker: true)

                if !systemAuthorized {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Theme.warning)
                            Text(OnboardingCopy.notifDeniedHelp)
                                .font(.footnote)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .foregroundStyle(Theme.primary)
                        }
                        .padding(Theme.Spacing.md)
                        .background(Theme.warning.opacity(0.08), in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task { await refreshStatus() }
        .task { _ = await NotificationScheduler.shared.requestAuthorizationIfNeeded() }
    }

    @MainActor
    private func refreshStatus() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        systemAuthorized = settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
            || settings.authorizationStatus == .ephemeral
    }

    private func applyAndAdvance() {
        let scheduler = NotificationScheduler.shared
        if settings.notifDailyReminderEnabled {
            scheduler.scheduleDailyReminder(at: settings.notifDailyReminderHour)
        } else {
            scheduler.cancelDailyReminder()
        }
        coordinator.advance()
    }
}

// §8 — shared toggle/picker block; Settings reuses this.
struct NotificationsControls: View {

    @Environment(AppSettings.self) private var settings
    let showsTimePicker: Bool

    var body: some View {
        @Bindable var bound = settings

        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Toggle(OnboardingCopy.notifDailyToggle, isOn: $bound.notifDailyReminderEnabled)
                .tint(Theme.primary)
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))

            if showsTimePicker, settings.notifDailyReminderEnabled {
                HStack {
                    Text("Reminder time")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Picker("Hour", selection: $bound.notifDailyReminderHour) {
                        ForEach(0..<24, id: \.self) { h in
                            Text(formatHour(h)).tag(h)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Theme.primary)
                }
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
            }

            Toggle(OnboardingCopy.notifLowBalanceToggle, isOn: $bound.notifLowBalanceEnabled)
                .tint(Theme.primary)
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))

            Toggle(OnboardingCopy.notifEndOfPeriodToggle, isOn: $bound.notifEndOfPeriodEnabled)
                .tint(Theme.primary)
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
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
}
