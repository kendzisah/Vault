import SwiftUI
import SwiftData
import RevenueCat
import UIKit

@main
struct VaultApp: App {

    let realContainer: ModelContainer

    @State private var settings: AppSettings
    @State private var purchase = PurchaseManager()
    @State private var coordinator: OnboardingCoordinator
    @State private var host: ModelContainerHost

    init() {
        // §9 — RevenueCat must be configured before any view tries to load
        // products. The API key is the public iOS app SDK key from the
        // RevenueCat dashboard.
        #if DEBUG
        Purchases.logLevel = .info
        #else
        Purchases.logLevel = .warn
        #endif
        Purchases.configure(withAPIKey: "appl_hcrfBYkRjZKLiMNREwodoyNngSr")

        // §6.5 — make every scrolling container transparent so the aurora
        // backdrop never gets covered by UIScrollView/UICollectionView's
        // default opaque systemBackground fill (which iOS 17 NavigationStack
        // and List both rely on).
        UIScrollView.appearance().backgroundColor = .clear
        UICollectionView.appearance().backgroundColor = .clear
        UITableView.appearance().backgroundColor = .clear
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance

        // §15 — UI tests can blank onboarding state via launch arguments.
        let settings: AppSettings
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-resetOnboarding") {
            let suite = UserDefaults(suiteName: "vault.test.\(UUID().uuidString)") ?? .standard
            settings = AppSettings(defaults: suite)
        } else {
            settings = AppSettings()
        }
        if args.contains("-bypassPaywall") { settings.isPurchased = true }
        self._settings = State(initialValue: settings)

        do {
            // §5.1 — local-only store with FileProtection.completeUnlessOpen.
            let schema = Schema([Envelope.self, Transaction.self, BudgetMonth.self])
            let url = ModelContainerURL.storeURL()
            let configuration = ModelConfiguration(
                schema: schema,
                url: url,
                cloudKitDatabase: .none
            )
            realContainer = try ModelContainer(for: schema, configurations: configuration)
            try ModelContainerURL.applyFileProtection(to: url)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }

        let host = ModelContainerHost(real: realContainer)
        self._host = State(initialValue: host)

        // §5.11 — restore demo container if user was in demo mode and TTL hasn't expired.
        if settings.demoModeActive {
            if Self.demoTTLExpired(startedAt: settings.demoModeStartedAt) {
                settings.demoModeActive = false
                settings.demoModeStartedAt = nil
                settings.hasCompletedOnboarding = false
                settings.onboardingResumeStep = OnboardingCoordinator.Step.paywallOrDemo.rawValue
            } else {
                host.switchToDemo()
            }
        }

        self._coordinator = State(initialValue: OnboardingCoordinator(settings: settings))
    }

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .environment(settings)
                .environment(purchase)
                .environment(coordinator)
                .environment(host)
                .modelContainer(host.current)
                // §5.11 — when the host swaps to/from the demo container, force a
                // full view-tree rebuild so SwiftData @Query bindings re-fetch
                // from the new container instead of holding onto the old one.
                .id(ObjectIdentifier(host.current))
                .task { await purchase.startObservingTransactions(settings: settings) }
                .onChange(of: scenePhase) { _, phase in
                    // §9 — catch sub expirations that happened while we were
                    // backgrounded. Apple's Transaction.updates fires on
                    // launch but not on every foreground.
                    if phase == .active {
                        Task { await purchase.refreshEntitlement(into: settings) }
                    }
                }
        }
    }

    // §17 q3 — demo persists for up to 7 days, then wipes.
    private static func demoTTLExpired(startedAt: Date?) -> Bool {
        guard let startedAt else { return true }
        return Date().timeIntervalSince(startedAt) > 7 * 24 * 60 * 60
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
