import SwiftUI
import RevenueCat

// §5.3 — shown the next time the paywall would appear, after a user tapped
// "Maybe later" on the regular paywall.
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
                        .font(.system(.title, design: .rounded).weight(.bold))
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
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.Aurora.violet)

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
        .scrollContentBackground(.hidden)
        .task {
            if !purchase.productsLoaded {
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
                .fill(Theme.Aurora.violet.opacity(0.18))
                .frame(width: 168, height: 168)
                .blur(radius: 12)
            Image("VaultLogoMark")
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 132, height: 132)
                .shadow(color: Theme.Aurora.magenta.opacity(0.5), radius: 24, y: 12)
        }
        .accessibilityHidden(true)
    }

    private var tierSelector: some View {
        PaywallTierSelector(
            selection: $selectedTier,
            annual: purchase.annualProduct,
            lifetime: purchase.lifetimeProduct,
            productsLoaded: purchase.productsLoaded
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
                    .background(Theme.danger.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
            }

            PrimaryActionButton(
                action: { Task { await beginPurchase() } },
                isLoading: purchase.phase == .purchasing,
                isEnabled: selectedPackageType != nil
            ) {
                Text(OnboardingCopy.paywallContinueCTA)
            }
        }
    }

    private var selectedPackageType: PackageType? {
        switch selectedTier {
        case .annual:   return purchase.annualPackage != nil ? .annual : nil
        case .lifetime: return purchase.lifetimePackage != nil ? .lifetime : nil
        }
    }

    private func beginPurchase() async {
        guard let type = selectedPackageType else { return }
        await purchase.purchase(packageType: type, into: settings)
    }
}
