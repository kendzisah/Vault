import Foundation
import Observation
import RevenueCat

// §9 — RevenueCat is the source of truth. We key on RC's `PackageType`
// (`.lifetime` / `.annual`) rather than App Store product identifiers so
// the app keeps working regardless of which underlying SKU the dashboard
// attaches to each package.
@Observable
@MainActor
final class PurchaseManager {

    enum Phase: Equatable {
        case idle
        case purchasing
        case error(String)
    }

    private(set) var lifetimePackage: Package?
    private(set) var annualPackage: Package?
    private(set) var phase: Phase = .idle
    private(set) var hasActiveSubscription: Bool = false
    private(set) var productsLoaded: Bool = false

    var lifetimeProduct: StoreProduct? { lifetimePackage?.storeProduct }
    var annualProduct: StoreProduct?   { annualPackage?.storeProduct }

    private var listenerTask: Task<Void, Never>?
    private weak var settings: AppSettings?

    // §9.1 — pull the current offering and store packages by RC PackageType.
    func loadProducts() async {
        do {
            let offerings = try await Purchases.shared.offerings()
            guard let offering = offerings.current ?? offerings.all.values.first else {
                productsLoaded = true
                phase = .error("No offering configured in RevenueCat. Check your dashboard's current offering.")
                return
            }
            var lifetime: Package?
            var annual: Package?
            for package in offering.availablePackages {
                switch package.packageType {
                case .lifetime: if lifetime == nil { lifetime = package }
                case .annual:   if annual   == nil { annual   = package }
                default:        break
                }
            }
            self.lifetimePackage = lifetime
            self.annualPackage = annual
            self.productsLoaded = true
            if lifetime == nil && annual == nil {
                phase = .error("Current offering has no Lifetime or Annual package.")
            } else if phase != .purchasing {
                phase = .idle
            }
        } catch {
            productsLoaded = true
            phase = .error(message(for: error))
        }
    }

    // §9.2 — purchase flow. Always goes through an RC Package.
    func purchase(packageType: PackageType, into settings: AppSettings) async {
        if !productsLoaded { await loadProducts() }
        let package: Package?
        switch packageType {
        case .lifetime: package = lifetimePackage
        case .annual:   package = annualPackage
        default:        package = nil
        }
        guard let package else {
            phase = .error("Couldn't reach the App Store. Check your connection and try again.")
            return
        }
        phase = .purchasing
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled {
                phase = .idle
                return
            }
            await applyEntitlement(from: result.customerInfo, into: settings)
            phase = .idle
            NotificationCenter.default.post(name: .vaultPurchaseCompleted, object: nil)
        } catch {
            phase = .error(message(for: error))
        }
    }

    // §9.3 — restore. Silent on no-op; never errors at the user.
    func restore(into settings: AppSettings) async {
        do {
            let info = try await Purchases.shared.restorePurchases()
            await applyEntitlement(from: info, into: settings)
        } catch {
            // Silent — §9.3.
        }
    }

    // §9 — fetches latest CustomerInfo from RC and updates settings.isPurchased.
    func refreshEntitlement(into settings: AppSettings) async {
        do {
            let info = try await Purchases.shared.customerInfo()
            await applyEntitlement(from: info, into: settings)
        } catch {
            // Network blip — don't blow away a previously known entitlement.
        }
    }

    private func applyEntitlement(from info: CustomerInfo, into settings: AppSettings) async {
        let entitled = !info.entitlements.active.isEmpty
        if settings.isPurchased != entitled {
            settings.isPurchased = entitled
            if entitled {
                NotificationCenter.default.post(name: .vaultPurchaseCompleted, object: nil)
            }
        }
        // A subscription entitlement has an expiration date; lifetime grants don't.
        let hasSub = info.entitlements.active.values.contains { $0.expirationDate != nil }
        self.hasActiveSubscription = hasSub
    }

    func startObservingTransactions(settings: AppSettings) async {
        self.settings = settings
        await loadProducts()
        await refreshEntitlement(into: settings)
        listenerTask?.cancel()
        listenerTask = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                guard let self else { return }
                if let settings = await self.settings {
                    await self.applyEntitlement(from: info, into: settings)
                }
            }
        }
    }

    private func message(for error: Error) -> String {
        if let rcError = error as? RevenueCat.ErrorCode {
            return message(for: rcError)
        }
        let nsError = error as NSError
        if let code = RevenueCat.ErrorCode(rawValue: nsError.code) {
            return message(for: code)
        }
        return "Something went wrong. Try again?"
    }

    private func message(for code: RevenueCat.ErrorCode) -> String {
        switch code {
        case .purchaseCancelledError:        return "Cancelled."
        case .networkError:                  return "Couldn't reach the App Store. Check your connection and try again."
        case .ineligibleError:               return "Not eligible for this offer."
        case .paymentPendingError:           return "Purchase pending — we'll let you know when it goes through."
        case .productNotAvailableForPurchaseError,
             .productAlreadyPurchasedError:  return "Already purchased — try restore."
        case .storeProblemError:             return "App Store is having trouble. Try again in a minute."
        case .configurationError:            return "Purchase setup isn't ready yet. Try again in a minute."
        case .offlineConnectionError:        return "Couldn't reach the App Store. Check your connection and try again."
        default:                             return "Something went wrong. Try again?"
        }
    }
}
