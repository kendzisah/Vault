import SwiftUI
import StoreKit

// §12.1 — shared tier-card UI used by PaywallView and SecondChancePaywallView.
// Lifetime is anchored as the recommended tier; annual sits below as the
// lower-commitment option.
struct PaywallTierSelector: View {

    enum Tier: Hashable { case annual, lifetime }

    @Binding var selection: Tier
    let annual: Product?
    let lifetime: Product?

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            TierCard(
                tier: .annual,
                title: OnboardingCopy.tierAnnualLabel,
                price: annual?.displayPrice ?? "—",
                suffix: OnboardingCopy.tierAnnualSuffix,
                badge: introOfferBadge(),
                isSelected: selection == .annual,
                isDisabled: annual == nil,
                onTap: { Haptics.tap(.light); selection = .annual }
            )
            TierCard(
                tier: .lifetime,
                title: OnboardingCopy.tierLifetimeLabel,
                price: lifetime?.displayPrice ?? "—",
                suffix: OnboardingCopy.tierLifetimeSuffix,
                badge: OnboardingCopy.recommendedBadge,
                isSelected: selection == .lifetime,
                isDisabled: lifetime == nil,
                onTap: { Haptics.tap(.light); selection = .lifetime }
            )
        }
    }

    // §11 — surface the App Store Connect intro offer if present (e.g. "first
    // year discounted"). Plain rendering, no special-case logic — Apple ships
    // the discounted price via product.subscription.introductoryOffer.
    private func introOfferBadge() -> String? {
        guard let offer = annual?.subscription?.introductoryOffer else { return nil }
        switch offer.paymentMode {
        case .freeTrial:    return "Free trial"
        case .payAsYouGo:   return OnboardingCopy.introOfferBadge
        case .payUpFront:   return OnboardingCopy.introOfferBadge
        default:            return OnboardingCopy.introOfferBadge
        }
    }

    var selectedProductID: String? {
        switch selection {
        case .annual:   return annual?.id
        case .lifetime: return lifetime?.id
        }
    }
}

private struct TierCard: View {
    let tier: PaywallTierSelector.Tier
    let title: String
    let price: String
    let suffix: String
    let badge: String?
    let isSelected: Bool
    let isDisabled: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Theme.primary : Theme.separator)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Theme.Spacing.xs) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Theme.primary, in: Capsule())
                        }
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(price)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                            .monospacedDigit()
                        Text(suffix)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(Theme.Spacing.md)
            .background(
                isSelected ? Theme.primaryLight : Theme.surface,
                in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Shape.cardRadius)
                    .stroke(
                        isSelected ? Theme.primary : Color.clear,
                        lineWidth: 2
                    )
            )
            .opacity(isDisabled ? 0.45 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : [.isButton])
        .accessibilityLabel("\(title), \(price) \(suffix)")
        .accessibilityHint(isDisabled
                           ? "Currently unavailable."
                           : (isSelected ? "Selected." : "Tap to select."))
    }
}
