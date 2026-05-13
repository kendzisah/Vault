import Foundation
import Observation
import StoreKit

// §9 — StoreKit 2. Receipt verification uses the JWS signature (§9.4); no external endpoint.
// Two products: lifetime non-consumable + annual auto-renewable subscription.
@Observable
@MainActor
final class PurchaseManager {

    enum Phase: Equatable {
        case idle
        case purchasing
        case error(String)
    }

    private(set) var products: [String: Product] = [:]
    private(set) var phase: Phase = .idle

    var lifetimeProduct: Product? { products[ProductCatalog.lifetime] }
    var annualProduct: Product?   { products[ProductCatalog.annual] }

    private var transactionListener: Task<Void, Never>?
    private weak var settings: AppSettings?

    func loadProducts() async {
        do {
            let fetched = try await Product.products(for: Array(ProductCatalog.allIDs))
            var byID: [String: Product] = [:]
            for p in fetched { byID[p.id] = p }
            products = byID
        } catch {
            phase = .error(message(for: error))
        }
    }

    // §9.2 — purchase flow. Caller picks which product.
    func purchase(productID: String, into settings: AppSettings) async {
        if products.isEmpty { await loadProducts() }
        guard let product = products[productID] else {
            phase = .error("Couldn't reach the App Store. Check your connection and try again.")
            return
        }
        phase = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case let .success(.verified(transaction)):
                await refreshEntitlement(into: settings)
                await transaction.finish()
                phase = .idle
                NotificationCenter.default.post(name: .vaultPurchaseCompleted, object: nil)
            case .success(.unverified):
                phase = .error("We couldn't verify the purchase. Try again?")
            case .userCancelled:
                phase = .idle
            case .pending:
                phase = .error("Purchase pending — we'll let you know when it goes through.")
            @unknown default:
                phase = .idle
            }
        } catch {
            phase = .error(message(for: error))
        }
    }

    // §9.3 — restore. Silent on no-op; never errors at the user.
    func restore(into settings: AppSettings) async {
        do {
            try await AppStore.sync()
            await refreshEntitlement(into: settings)
        } catch {
            // Silent — §9.3.
        }
    }

    // §9 — walks current entitlements and updates settings.isPurchased.
    // Called on launch, on Transaction.updates, and on scenePhase .active.
    func refreshEntitlement(into settings: AppSettings) async {
        var entitlements: [StoreKit.Transaction] = []
        for await result in StoreKit.Transaction.currentEntitlements {
            if case let .verified(t) = result {
                entitlements.append(t)
            }
        }
        let entitled = Self.entitled(in: entitlements, now: Date())
        if settings.isPurchased != entitled {
            settings.isPurchased = entitled
            if entitled {
                NotificationCenter.default.post(name: .vaultPurchaseCompleted, object: nil)
            }
        }
        // Side-channel: track active subscription so Settings can hide/show "Manage subscription".
        let hasActiveSub = entitlements.contains { t in
            t.productID == ProductCatalog.annual
                && t.revocationDate == nil
                && (t.expirationDate.map { $0 > Date() } ?? false)
        }
        self.hasActiveSubscription = hasActiveSub
    }

    private(set) var hasActiveSubscription: Bool = false

    // §9 — pure entitlement resolver, exposed for tests.
    nonisolated static func entitled(in transactions: [StoreKit.Transaction], now: Date) -> Bool {
        for t in transactions {
            guard ProductCatalog.allIDs.contains(t.productID) else { continue }
            guard t.revocationDate == nil else { continue }
            if let expires = t.expirationDate {
                if expires > now { return true }
            } else {
                // Non-consumable (lifetime) — owned forever once verified.
                return true
            }
        }
        return false
    }

    // Production hardening — listens for entitlements that arrive after the
    // purchase sheet closes (interrupted flows, ask-to-buy approvals,
    // sub renewals, revocations).
    func startObservingTransactions(settings: AppSettings) async {
        self.settings = settings
        await loadProducts()
        await refreshEntitlement(into: settings)
        transactionListener?.cancel()
        transactionListener = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard let self else { return }
                if case let .verified(transaction) = result {
                    await self.applyEntitlement(transaction: transaction)
                }
            }
        }
    }

    private func applyEntitlement(transaction: StoreKit.Transaction) async {
        guard let settings else {
            await transaction.finish()
            return
        }
        await refreshEntitlement(into: settings)
        await transaction.finish()
    }

    private func message(for error: Error) -> String {
        if let storeError = error as? StoreKitError {
            switch storeError {
            case .userCancelled:            return "Cancelled."
            case .networkError:             return "Couldn't reach the App Store. Check your connection and try again."
            case .notAvailableInStorefront: return "Not available in your region."
            default:                        return "Something went wrong. Try again?"
            }
        }
        return "Something went wrong. Try again?"
    }
}
