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

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.currencyCode = defaults.string(forKey: Keys.currencyCode)
            ?? Locale.current.currency?.identifier
            ?? "USD"
        self.isPurchased = defaults.bool(forKey: Keys.isPurchased)
        self.lastBackup = defaults.object(forKey: Keys.lastBackup) as? Date
        self.widgetSnapshotVersion = defaults.integer(forKey: Keys.widgetSnapshotVersion)
    }

    private enum Keys {
        static let currencyCode          = "vault.settings.currencyCode"
        static let isPurchased           = "vault.settings.isPurchased"
        static let lastBackup            = "vault.settings.lastBackup"
        static let widgetSnapshotVersion = "vault.settings.widgetSnapshotVersion"
    }
}
