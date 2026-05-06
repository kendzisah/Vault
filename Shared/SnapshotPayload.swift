import Foundation

// §11.2 — App Group key contract. The main app encodes; the widget decodes.
// Lives in Shared/ so a schema change can't drift between writer and reader.
struct SnapshotPayload: Codable, Equatable {
    let totalBudgeted: Double
    let totalSpent: Double
    let totalLeft: Double
    let fraction: Double
    let topEnvelopes: [TopEnvelope]
    let monthLabel: String
    let snapshotVersion: Int

    struct TopEnvelope: Codable, Equatable {
        let name: String
        let colorHex: String
        let left: Double
        let fraction: Double
    }

    static let appGroup = "group.com.flocktechnologies.vault.app"

    enum Keys {
        static let totalBudgeted    = "totalBudgeted"
        static let totalSpent       = "totalSpent"
        static let totalLeft        = "totalLeft"
        static let fraction         = "fraction"
        static let topEnvelopes     = "topEnvelopes"
        static let monthLabel       = "monthLabel"
        static let snapshotVersion  = "snapshotVersion"
    }

    func write(to defaults: UserDefaults) {
        defaults.set(totalBudgeted, forKey: Keys.totalBudgeted)
        defaults.set(totalSpent, forKey: Keys.totalSpent)
        defaults.set(totalLeft, forKey: Keys.totalLeft)
        defaults.set(fraction, forKey: Keys.fraction)
        defaults.set(monthLabel, forKey: Keys.monthLabel)
        defaults.set(snapshotVersion, forKey: Keys.snapshotVersion)
        if let data = try? JSONEncoder().encode(topEnvelopes) {
            defaults.set(data, forKey: Keys.topEnvelopes)
        }
    }

    static func read(from defaults: UserDefaults) -> SnapshotPayload? {
        guard defaults.object(forKey: Keys.snapshotVersion) != nil else { return nil }
        let topData = defaults.data(forKey: Keys.topEnvelopes) ?? Data()
        let top = (try? JSONDecoder().decode([TopEnvelope].self, from: topData)) ?? []
        return SnapshotPayload(
            totalBudgeted: defaults.double(forKey: Keys.totalBudgeted),
            totalSpent: defaults.double(forKey: Keys.totalSpent),
            totalLeft: defaults.double(forKey: Keys.totalLeft),
            fraction: defaults.double(forKey: Keys.fraction),
            topEnvelopes: top,
            monthLabel: defaults.string(forKey: Keys.monthLabel) ?? "",
            snapshotVersion: defaults.integer(forKey: Keys.snapshotVersion)
        )
    }
}
