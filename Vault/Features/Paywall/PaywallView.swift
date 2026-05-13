import SwiftUI
import StoreKit

// §12.1 — pre-purchase gate. Trust → tier selector → CTA.
struct PaywallView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase
    // Coordinator is injected only inside the onboarding flow. Outside it
    // (post-onboarding paywall re-entry), the optional env returns nil and
    // we hide the "Maybe later" demo escape hatch.
    @Environment(OnboardingCoordinator.self) private var coordinator

    // §5.3 — onboarding can listen for purchase completion to advance.
    var onPurchaseComplete: (() -> Void)? = nil
    // Hides the "Maybe later → demo" CTA when the paywall is mounted outside
    // the onboarding flow (e.g. after a sub lapses post-onboarding).
    var allowDismissToDemo: Bool = true

    @State private var selectedTier: PaywallTierSelector.Tier = .lifetime

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                hero
                    .padding(.top, Theme.Spacing.xxl)

                VStack(spacing: Theme.Spacing.xs) {
                    Text("Vault")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)

                    tagline
                }

                trustPillars
                    .padding(.horizontal, Theme.Spacing.lg)

                tierSelector
                    .padding(.horizontal, Theme.Spacing.lg)

                faqSection
                    .padding(.horizontal, Theme.Spacing.lg)

                primaryCTA
                    .padding(.horizontal, Theme.Spacing.lg)

                Button("Restore Purchase") {
                    Task { await purchase.restore(into: settings) }
                }
                .font(.subheadline)
                .foregroundStyle(Theme.primary)
                .accessibilityHint("Restores a previous purchase made with this Apple ID.")

                if allowDismissToDemo {
                    Button {
                        Haptics.tap(.light)
                        coordinator.userDismissedPaywall()
                    } label: {
                        Text(OnboardingCopy.maybeLaterCTA)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(minHeight: 44)
                    }
                    .accessibilityHint("Skip the paywall and explore Vault with sample data.")
                }

                Text("No account. No data shared.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.bottom, Theme.Spacing.xl)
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

    private var tierSelector: some View {
        PaywallTierSelector(
            selection: $selectedTier,
            annual: purchase.annualProduct,
            lifetime: purchase.lifetimeProduct
        )
    }

    private var faqSection: some View {
        VStack(spacing: Theme.Spacing.xs) {
            ForEach(OnboardingCopy.paywallFAQ.indices, id: \.self) { i in
                let item = OnboardingCopy.paywallFAQ[i]
                DisclosureGroup {
                    Text(item.answer)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.top, Theme.Spacing.xs)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    Text(item.question)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                }
                .tint(Theme.primary)
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
            }
        }
    }

    private var hero: some View {
        ZStack {
            ForEach(0..<3) { idx in
                Circle()
                    .stroke(Theme.primary.opacity(0.12), style: .init(lineWidth: 1, dash: [4, 4]))
                    .frame(width: 160 + CGFloat(idx) * 36)
            }
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(
                    colors: [Theme.primary, Theme.primary.opacity(0.78)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .frame(width: 120, height: 120)
                .overlay {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 56, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .shadow(color: Theme.primary.opacity(0.35), radius: 24, y: 12)
        }
        .accessibilityHidden(true)
    }

    private var tagline: some View {
        (Text("Your budget. Your device. ")
            .foregroundStyle(Theme.textSecondary)
         + Text("Nobody else's.")
            .foregroundStyle(Theme.textPrimary))
        .font(.title3)
        .multilineTextAlignment(.center)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    private var trustPillars: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            pillar(symbol: "lock.fill",
                   title: "No bank credentials ever",
                   subtitle: "Type it in, own it forever.")
            pillar(symbol: "wifi.slash",
                   title: "Works completely offline",
                   subtitle: "Zero network calls. Verified.")
            pillar(symbol: "checkmark.shield.fill",
                   title: "Subscribe or buy once.",
                   subtitle: "Your choice. Same privacy either way.")
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
    }

    private func pillar(symbol: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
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
                    .accessibilityAddTraits(.isStaticText)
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
            .accessibilityLabel(ctaAccessibilityLabel)
        }
    }

    private var selectedProductID: String? {
        switch selectedTier {
        case .annual:   return purchase.annualProduct?.id
        case .lifetime: return purchase.lifetimeProduct?.id
        }
    }

    private var ctaAccessibilityLabel: String {
        switch selectedTier {
        case .annual:
            let price = purchase.annualProduct?.displayPrice ?? ""
            return "Continue with yearly \(price)"
        case .lifetime:
            let price = purchase.lifetimeProduct?.displayPrice ?? ""
            return "Continue with lifetime \(price)"
        }
    }

    private func beginPurchase() async {
        guard let id = selectedProductID else { return }
        await purchase.purchase(productID: id, into: settings)
    }
}

#Preview {
    PaywallView()
        .environment(AppSettings())
        .environment(PurchaseManager())
        .environment(OnboardingCoordinator())
}
