import Foundation

// §9 — central namespace for the App Store product IDs Vault sells.
// These IDs are baked into the binary forever; never rename.
enum ProductCatalog {

    static let lifetime = "com.flocktechnologies.vault.app.unlock"
    static let annual   = "com.flocktechnologies.vault.sub.yearly"

    static let allIDs: Set<String> = [lifetime, annual]

    static func isSubscription(_ id: String) -> Bool {
        id == annual
    }
}
