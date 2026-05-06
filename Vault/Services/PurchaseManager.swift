import Foundation
import Observation
import StoreKit

// §9 — StoreKit 2. The product ID is the only source of truth; receipt verification
// uses the JWS signature (§9.4), no external endpoint.
@Observable
@MainActor
final class PurchaseManager {

    static let productID = "com.flocktechnologies.vault.app.unlock"

    enum Phase: Equatable {
        case idle
        case purchasing
        case error(String)
    }

    private(set) var product: Product?
    private(set) var phase: Phase = .idle

    private var transactionListener: Task<Void, Never>?
    private weak var settings: AppSettings?

    func loadProduct() async {
        do {
            let products = try await Product.products(for: [Self.productID])
            product = products.first
        } catch {
            phase = .error(message(for: error))
        }
    }

    // §9.2 — purchase flow.
    func purchase(into settings: AppSettings) async {
        if product == nil { await loadProduct() }
        guard let product else {
            phase = .error("Couldn't reach the App Store. Check your connection and try again.")
            return
        }
        phase = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case let .success(.verified(transaction)):
                settings.isPurchased = true
                await transaction.finish()
                phase = .idle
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
            for await result in StoreKit.Transaction.currentEntitlements {
                if case let .verified(transaction) = result,
                   transaction.productID == Self.productID {
                    settings.isPurchased = true
                    await transaction.finish()
                }
            }
        } catch {
            // Silent — §9.3.
        }
    }

    // Production hardening — listens for entitlements that arrive after the
    // purchase sheet closes (interrupted flows, ask-to-buy approvals, etc.).
    func startObservingTransactions(settings: AppSettings) async {
        self.settings = settings
        await loadProduct()
        transactionListener?.cancel()
        transactionListener = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard let self else { return }
                if case let .verified(transaction) = result,
                   transaction.productID == Self.productID {
                    await self.applyEntitlement(transaction: transaction)
                }
            }
        }
    }

    private func applyEntitlement(transaction: StoreKit.Transaction) async {
        settings?.isPurchased = true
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
