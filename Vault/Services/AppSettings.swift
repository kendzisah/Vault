import Foundation
import Observation

// §8.4 — UserDefaults-backed settings. @Observable so SwiftUI re-renders when
// any of these flip. Never written to App Group defaults; widget bridge is separate.
@Observable
final class AppSettings {

    private let defaults: UserDefaults

    var currencyCode: String {
        didSet { defaults.set(currencyCode, forKey: Keys.currencyCode) }
    }

    var isPurchased: Bool {
        didSet { defaults.set(isPurchased, forKey: Keys.isPurchased) }
    }

    var lastBackup: Date? {
        didSet { defaults.set(lastBackup, forKey: Keys.lastBackup) }
    }

    var widgetSnapshotVersion: Int {
        didSet { defaults.set(widgetSnapshotVersion, forKey: Keys.widgetSnapshotVersion) }
    }

    // MARK: - Onboarding

    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding) }
    }

    var onboardingResumeStep: String? {
        didSet { defaults.set(onboardingResumeStep, forKey: Keys.onboardingResumeStep) }
    }

    var hasSeenCoachmarks: Bool {
        didSet { defaults.set(hasSeenCoachmarks, forKey: Keys.hasSeenCoachmarks) }
    }

    var appLockEnabled: Bool {
        didSet { defaults.set(appLockEnabled, forKey: Keys.appLockEnabled) }
    }

    var attributionSource: String? {
        didSet { defaults.set(attributionSource, forKey: Keys.attributionSource) }
    }

    var asaAttributionToken: String? {
        didSet { defaults.set(asaAttributionToken, forKey: Keys.asaAttributionToken) }
    }

    var notifDailyReminderEnabled: Bool {
        didSet { defaults.set(notifDailyReminderEnabled, forKey: Keys.notifDailyReminderEnabled) }
    }

    var notifDailyReminderHour: Int {
        didSet { defaults.set(notifDailyReminderHour, forKey: Keys.notifDailyReminderHour) }
    }

    var notifLowBalanceEnabled: Bool {
        didSet { defaults.set(notifLowBalanceEnabled, forKey: Keys.notifLowBalanceEnabled) }
    }

    var notifLowBalanceThreshold: Double {
        didSet { defaults.set(notifLowBalanceThreshold, forKey: Keys.notifLowBalanceThreshold) }
    }

    var notifEndOfPeriodEnabled: Bool {
        didSet { defaults.set(notifEndOfPeriodEnabled, forKey: Keys.notifEndOfPeriodEnabled) }
    }

    var demoModeActive: Bool {
        didSet { defaults.set(demoModeActive, forKey: Keys.demoModeActive) }
    }

    var demoModeStartedAt: Date? {
        didSet { defaults.set(demoModeStartedAt, forKey: Keys.demoModeStartedAt) }
    }

    var paywallDismissedAt: Date? {
        didSet { defaults.set(paywallDismissedAt, forKey: Keys.paywallDismissedAt) }
    }

    var defaultEnvelopeFrequency: String {
        didSet { defaults.set(defaultEnvelopeFrequency, forKey: Keys.defaultEnvelopeFrequency) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.currencyCode = defaults.string(forKey: Keys.currencyCode)
            ?? Locale.current.currency?.identifier
            ?? "USD"
        self.isPurchased = defaults.bool(forKey: Keys.isPurchased)
        self.lastBackup = defaults.object(forKey: Keys.lastBackup) as? Date
        self.widgetSnapshotVersion = defaults.integer(forKey: Keys.widgetSnapshotVersion)

        self.hasCompletedOnboarding = defaults.bool(forKey: Keys.hasCompletedOnboarding)
        self.onboardingResumeStep   = defaults.string(forKey: Keys.onboardingResumeStep)
        self.hasSeenCoachmarks      = defaults.bool(forKey: Keys.hasSeenCoachmarks)
        self.appLockEnabled         = defaults.bool(forKey: Keys.appLockEnabled)
        self.attributionSource      = defaults.string(forKey: Keys.attributionSource)
        self.asaAttributionToken    = defaults.string(forKey: Keys.asaAttributionToken)

        // Notifications default ON (spec §17 q2 — confirmed default).
        self.notifDailyReminderEnabled = defaults.object(forKey: Keys.notifDailyReminderEnabled) as? Bool ?? true
        self.notifDailyReminderHour    = defaults.object(forKey: Keys.notifDailyReminderHour)    as? Int  ?? 20
        self.notifLowBalanceEnabled    = defaults.object(forKey: Keys.notifLowBalanceEnabled)    as? Bool ?? true
        self.notifLowBalanceThreshold  = defaults.object(forKey: Keys.notifLowBalanceThreshold)  as? Double ?? 0.2
        self.notifEndOfPeriodEnabled   = defaults.object(forKey: Keys.notifEndOfPeriodEnabled)   as? Bool ?? true

        self.demoModeActive          = defaults.bool(forKey: Keys.demoModeActive)
        self.demoModeStartedAt       = defaults.object(forKey: Keys.demoModeStartedAt) as? Date
        self.paywallDismissedAt      = defaults.object(forKey: Keys.paywallDismissedAt) as? Date
        self.defaultEnvelopeFrequency = defaults.string(forKey: Keys.defaultEnvelopeFrequency) ?? "monthly"
    }

    private enum Keys {
        static let currencyCode          = "vault.settings.currencyCode"
        static let isPurchased           = "vault.settings.isPurchased"
        static let lastBackup            = "vault.settings.lastBackup"
        static let widgetSnapshotVersion = "vault.settings.widgetSnapshotVersion"

        static let hasCompletedOnboarding = "vault.settings.hasCompletedOnboarding"
        static let onboardingResumeStep   = "vault.settings.onboardingResumeStep"
        static let hasSeenCoachmarks      = "vault.settings.hasSeenCoachmarks"
        static let appLockEnabled         = "vault.settings.appLockEnabled"
        static let attributionSource      = "vault.settings.attributionSource"
        static let asaAttributionToken    = "vault.settings.asaAttributionToken"

        static let notifDailyReminderEnabled = "vault.settings.notif.dailyReminder"
        static let notifDailyReminderHour    = "vault.settings.notif.dailyReminderHour"
        static let notifLowBalanceEnabled    = "vault.settings.notif.lowBalance"
        static let notifLowBalanceThreshold  = "vault.settings.notif.lowBalanceThreshold"
        static let notifEndOfPeriodEnabled   = "vault.settings.notif.endOfPeriod"

        static let demoModeActive       = "vault.settings.demoModeActive"
        static let demoModeStartedAt    = "vault.settings.demoModeStartedAt"
        static let paywallDismissedAt   = "vault.settings.paywallDismissedAt"
        static let defaultEnvelopeFrequency = "vault.settings.defaultEnvelopeFrequency"
    }
}
