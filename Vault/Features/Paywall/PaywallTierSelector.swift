import SwiftUI
import RevenueCat

// §12.1 — shared tier-card UI used by PaywallView and SecondChancePaywallView.
struct PaywallTierSelector: View {

    enum Tier: Hashable { case annual, lifetime }

    @Binding var selection: Tier
    let annual: StoreProduct?
    let lifetime: StoreProduct?
    var freeTrialEnabled: Bool = false
    var productsLoaded: Bool = true

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            TierCard(
                title: OnboardingCopy.tierAnnualLabel,
                price: annualPriceText,
                suffix: annualSuffixText,
                badge: annualBadge,
                trialLine: annualTrialLine,
                isSelected: selection == .annual,
                isDisabled: productsLoaded && annual == nil,
                onTap: { Haptics.tap(.light); selection = .annual }
            )
            // Lifetime is hidden while the free-trial toggle is on — trials
            // only apply to the subscription, so showing a non-trial tier
            // alongside is confusing.
            if !freeTrialEnabled {
                TierCard(
                    title: OnboardingCopy.tierLifetimeLabel,
                    price: lifetime?.localizedPriceString ?? "—",
                    suffix: OnboardingCopy.tierLifetimeSuffix,
                    badge: OnboardingCopy.recommendedBadge,
                    trialLine: nil,
                    isSelected: selection == .lifetime,
                    isDisabled: productsLoaded && lifetime == nil,
                    onTap: { Haptics.tap(.light); selection = .lifetime }
                )
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: freeTrialEnabled)
    }

    static func hasIntroductoryOffer(annual: StoreProduct?, lifetime: StoreProduct?) -> Bool {
        annual?.introductoryDiscount != nil || lifetime?.introductoryDiscount != nil
    }

    // MARK: - Annual rendering

    private var annualPriceText: String {
        guard freeTrialEnabled, let offer = annual?.introductoryDiscount else {
            return annual?.localizedPriceString ?? "—"
        }
        if offer.paymentMode == .freeTrial {
            return "Free"
        }
        return offer.localizedPriceString
    }

    private var annualSuffixText: String {
        guard freeTrialEnabled, let offer = annual?.introductoryDiscount else {
            return OnboardingCopy.tierAnnualSuffix
        }
        return "for \(describe(offer.subscriptionPeriod))"
    }

    private var annualTrialLine: String? {
        guard freeTrialEnabled,
              let offer = annual?.introductoryDiscount,
              let price = annual?.localizedPriceString else { return nil }
        if offer.paymentMode == .freeTrial {
            return "Then \(price) / year. Cancel anytime."
        }
        return "Then \(price) / year."
    }

    private var annualBadge: String? {
        guard let offer = annual?.introductoryDiscount else { return nil }
        switch offer.paymentMode {
        case .freeTrial: return "Free trial"
        case .payAsYouGo, .payUpFront: return OnboardingCopy.introOfferBadge
        }
    }

    private func describe(_ period: SubscriptionPeriod) -> String {
        let value = period.value
        let unit: String
        switch period.unit {
        case .day:   unit = value == 1 ? "day"   : "days"
        case .week:  unit = value == 1 ? "week"  : "weeks"
        case .month: unit = value == 1 ? "month" : "months"
        case .year:  unit = value == 1 ? "year"  : "years"
        }
        return "\(value) \(unit)"
    }
}

private struct TierCard: View {
    let title: String
    let price: String
    let suffix: String
    let badge: String?
    let trialLine: String?
    let isSelected: Bool
    let isDisabled: Bool
    let onTap: () -> Void

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.35))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: Theme.Spacing.xs) {
                        Text(title)
                            .font(.system(.headline, design: .rounded))
                            .foregroundStyle(Color.white)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(isSelected ? Theme.Aurora.violet : .white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    isSelected ? AnyShapeStyle(Color.white) : AnyShapeStyle(Theme.Gradient.auroraButton),
                                    in: Capsule()
                                )
                        }
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(price)
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(Color.white)
                            .monospacedDigit()
                        Text(suffix)
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(isSelected ? 0.85 : 0.6))
                    }
                    if let trialLine {
                        Text(trialLine)
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(isSelected ? 0.85 : 0.6))
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(Theme.Spacing.md)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
                    .stroke(
                        isSelected ? Color.white.opacity(0.35) : Color.white.opacity(0.12),
                        lineWidth: 0.75
                    )
            )
            .shadow(color: isSelected ? Theme.Aurora.violet.opacity(0.55) : .black.opacity(0.25),
                    radius: isSelected ? 22 : 14, y: isSelected ? 10 : 8)
            .opacity(isDisabled ? 0.85 : 1.0)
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

    @ViewBuilder
    private var background: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Shape.cardRadius, style: .continuous)
        if isSelected {
            shape.fill(Theme.Gradient.auroraButton)
                .overlay(
                    shape.fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .blendMode(.plusLighter)
                )
        } else if reduceTransparency {
            shape.fill(Theme.Aurora.glassFillFallback)
        } else {
            shape.fill(.ultraThinMaterial)
        }
    }
}
