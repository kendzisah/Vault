import SwiftUI
import StoreKit

// §5.3 — shown the next time the paywall would appear, after a user tapped
// "Maybe later" on the regular paywall. Same products, softer framing,
// "Stay in the demo" instead of "Maybe later" so we don't loop forever.
struct SecondChancePaywallView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase
    @Environment(OnboardingCoordinator.self) private var coordinator

    var onPurchaseComplete: (() -> Void)? = nil

    @State private var selectedTier: PaywallTierSelector.Tier = .lifetime

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                hero
                    .padding(.top, Theme.Spacing.xl)

                VStack(spacing: Theme.Spacing.xs) {
                    Text(OnboardingCopy.secondChanceHeadline)
                        .font(.title.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                    Text(OnboardingCopy.secondChanceBody)
                        .font(.body)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Theme.Spacing.lg)
                }
                .padding(.horizontal, Theme.Spacing.lg)

                tierSelector
                    .padding(.horizontal, Theme.Spacing.lg)

                primaryCTA
                    .padding(.horizontal, Theme.Spacing.lg)

                Button("Restore Purchase") {
                    Task { await purchase.restore(into: settings) }
                }
                .font(.subheadline)
                .foregroundStyle(Theme.primary)

                Button {
                    Haptics.tap(.light)
                    coordinator.dismissSecondChanceToDemo()
                } label: {
                    Text(OnboardingCopy.stayInDemoCTA)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: 44)
                }
                .accessibilityHint("Return to the sample budget. You can still buy later from Settings.")

                Spacer(minLength: Theme.Spacing.xl)
            }
        }
        .background(Theme.background)
        .task {
            if purchase.products.isEmpty {
                await purchase.loadProducts()
            }
        }
        .onChange(of: settings.isPurchased) { _, newValue in
            if newValue { onPurchaseComplete?() }
        }
    }

    // MARK: - Sections

    private var hero: some View {
        ZStack {
            Circle()
                .fill(Theme.primary.opacity(0.10))
                .frame(width: 132, height: 132)
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(Theme.primary)
        }
        .accessibilityHidden(true)
    }

    private var tierSelector: some View {
        PaywallTierSelector(
            selection: $selectedTier,
            annual: purchase.annualProduct,
            lifetime: purchase.lifetimeProduct
        )
    }

    @ViewBuilder
    private var primaryCTA: some View {
        VStack(spacing: Theme.Spacing.sm) {
            if case let .error(message) = purchase.phase {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.sm)
                    .padding(.horizontal, Theme.Spacing.md)
                    .background(Theme.danger.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
            }

            Button {
                Task { await beginPurchase() }
            } label: {
                ZStack {
                    if purchase.phase == .purchasing {
                        HStack(spacing: Theme.Spacing.sm) {
                            ProgressView().controlSize(.small).tint(.white)
                            Text("Processing…")
                        }
                    } else {
                        Text(OnboardingCopy.paywallContinueCTA)
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Theme.primary, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
            }
            .disabled(purchase.phase == .purchasing || selectedProductID == nil)
        }
    }

    private var selectedProductID: String? {
        switch selectedTier {
        case .annual:   return purchase.annualProduct?.id
        case .lifetime: return purchase.lifetimeProduct?.id
        }
    }

    private func beginPurchase() async {
        guard let id = selectedProductID else { return }
        await purchase.purchase(productID: id, into: settings)
    }
}
