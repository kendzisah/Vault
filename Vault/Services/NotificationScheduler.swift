import Foundation
import UserNotifications

// §10 — wraps UNUserNotificationCenter. Identifiers namespaced as `vault.notif.*`.
@MainActor
final class NotificationScheduler {

    static let shared = NotificationScheduler()

    private enum ID {
        static let daily = "vault.notif.daily"
        static func lowBalance(_ envelopeID: UUID) -> String {
            "vault.notif.lowBalance.\(envelopeID.uuidString)"
        }
        static func endOfPeriod(_ envelopeID: UUID) -> String {
            "vault.notif.endOfPeriod.\(envelopeID.uuidString)"
        }
    }

    private let lowBalanceFiredKeyPrefix = "vault.notif.lowBalance.fired."
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let current = await center.notificationSettings()
        switch current.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        @unknown default: return false
        }
    }

    func scheduleDailyReminder(at hour: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [ID.daily])

        let content = UNMutableNotificationContent()
        content.title = "Vault"
        content.body = OnboardingCopy.dailyReminderBodies.randomElement()
            ?? "Log today's spending in Vault."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        let request = UNNotificationRequest(identifier: ID.daily, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelDailyReminder() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [ID.daily])
    }

    // §10.3
    func scheduleEndOfPeriodSummary(for envelope: Envelope, fireDate: Date) {
        let center = UNUserNotificationCenter.current()
        let id = ID.endOfPeriod(envelope.id)
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "Vault"
        content.body = "\(envelope.name) period wrapped up — open Vault to see your summary."
        content.sound = .default

        var dateComponents = Calendar.current.dateComponents([.year, .month, .day], from: fireDate)
        dateComponents.hour = 9
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelEndOfPeriodSummary(for envelope: Envelope) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [ID.endOfPeriod(envelope.id)])
    }

    // §10.2 — pure helper extracted for tests.
    nonisolated static func crossesLowBalance(remaining: Double, budget: Double, threshold: Double) -> Bool {
        guard budget > 0 else { return false }
        return (remaining / budget) < threshold
    }

    func evaluateLowBalanceTriggers(
        for envelopes: [Envelope],
        settings: AppSettings
    ) {
        guard settings.notifLowBalanceEnabled else { return }
        let center = UNUserNotificationCenter.current()
        let threshold = settings.notifLowBalanceThreshold
        let key = Self.periodKey(for: MonthRange.current)

        for envelope in envelopes {
            let remaining = envelope.remainingThisMonth
            let budget = envelope.budgetedAmount
            guard Self.crossesLowBalance(remaining: remaining, budget: budget, threshold: threshold) else {
                continue
            }
            let firedKey = "\(lowBalanceFiredKeyPrefix)\(envelope.id.uuidString).\(key)"
            if defaults.bool(forKey: firedKey) { continue }

            let content = UNMutableNotificationContent()
            content.title = "Vault"
            content.body = "Heads up: only \(formattedRemaining(remaining, settings: settings)) left in \(envelope.name) this period."
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            let request = UNNotificationRequest(
                identifier: ID.lowBalance(envelope.id),
                content: content,
                trigger: trigger
            )
            center.add(request)
            defaults.set(true, forKey: firedKey)
        }
    }

    func resetLowBalanceFlag(for envelope: Envelope) {
        let key = Self.periodKey(for: MonthRange.current)
        defaults.removeObject(forKey: "\(lowBalanceFiredKeyPrefix)\(envelope.id.uuidString).\(key)")
    }

    private static func periodKey(for month: MonthRange) -> String {
        String(format: "%04d-%02d", month.year, month.month)
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private func formattedRemaining(_ value: Double, settings: AppSettings) -> String {
        CurrencyFormatter.format(value, code: settings.currencyCode)
    }
}
