import SwiftUI
import SwiftData

@main
struct VaultApp: App {

    let container: ModelContainer

    @State private var settings = AppSettings()
    @State private var purchase = PurchaseManager()

    init() {
        do {
            // §5.1 — local-only store with FileProtection.completeUnlessOpen.
            let schema = Schema([Envelope.self, Transaction.self, BudgetMonth.self])
            let url = ModelContainerURL.storeURL()
            let configuration = ModelConfiguration(
                schema: schema,
                url: url,
                cloudKitDatabase: .none
            )
            container = try ModelContainer(for: schema, configurations: configuration)
            try ModelContainerURL.applyFileProtection(to: url)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(purchase)
                .task { await purchase.startObservingTransactions(settings: settings) }
        }
        .modelContainer(container)
    }
}

// §5.1 storage helper — kept separate so VaultApp init stays readable.
enum ModelContainerURL {
    static func storeURL() -> URL {
        let url = URL.applicationSupportDirectory.appending(path: "Vault.store")
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        return url
    }

    static func applyFileProtection(to url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.completeUnlessOpen],
            ofItemAtPath: url.path
        )
    }
}
