import SwiftUI
import RevenueCat

// §12.1 — pre-purchase gate. Scrolling content above, fixed payment options
// pinned to the bottom. Aurora backdrop is provided by the root.
struct PaywallView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase
    @Environment(OnboardingCoordinator.self) private var coordinator

    var onPurchaseComplete: (() -> Void)? = nil
    var allowDismissToDemo: Bool = true

    @State private var selectedTier: PaywallTierSelector.Tier = .lifetime
    @State private var freeTrialEnabled: Bool = false
    @State private var scrolledToEnd: Bool = false

    private let scrollCoordinateSpace = "paywallScroll"

    var body: some View {
        ZStack(alignment: .bottom) {
            scrollingContent
            stickyFooter
        }
        .task {
            if !purchase.productsLoaded {
                await purchase.loadProducts()
            }
        }
        .onChange(of: settings.isPurchased) { _, newValue in
            if newValue { onPurchaseComplete?() }
        }
        .onChange(of: freeTrialEnabled) { _, isOn in
            // Free trials only apply to the annual subscription — when the
            // toggle turns on, pivot the user onto the annual tier so they
            // aren't sitting on a hidden lifetime card.
            if isOn && selectedTier != .annual {
                selectedTier = .annual
            }
        }
    }

    // MARK: - Scrolling content

    private var scrollingContent: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                hero
                trustPillars
                    .padding(.horizontal, Theme.Spacing.lg)
                featuresSection
                    .padding(.horizontal, Theme.Spacing.lg)
                bottomSentinel
                Color.clear.frame(height: stickyFooterReservedHeight)
            }
        }
        .scrollContentBackground(.hidden)
        .coordinateSpace(name: scrollCoordinateSpace)
        .onPreferenceChange(BottomSentinelKey.self) { isVisible in
            if isVisible != scrolledToEnd { scrolledToEnd = isVisible }
        }
    }

    private var bottomSentinel: some View {
        GeometryReader { geo in
            let frame = geo.frame(in: .named(scrollCoordinateSpace))
            let parentHeight = geo.bounds(of: .named(scrollCoordinateSpace))?.height ?? 0
            let visible = frame.minY < parentHeight - stickyFooterReservedHeight + 80
            Color.clear.preference(key: BottomSentinelKey.self, value: visible)
        }
        .frame(height: 1)
    }

    private var stickyFooterReservedHeight: CGFloat {
        var h: CGFloat = 0
        h += 56              // CTA
        h += 180             // tier cards
        h += 44              // restore + maybe-later row
        h += 32              // scroll hint
        if hasIntroOffer { h += 50 }
        h += Theme.Spacing.md * 2
        return h
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(spacing: Theme.Spacing.md) {
            ZStack {
                ForEach(0..<3) { idx in
                    Circle()
                        .stroke(
                            Color.white.opacity(0.16 - Double(idx) * 0.04),
                            style: .init(lineWidth: 0.75, dash: [4, 6])
                        )
                        .frame(
                            width: 180 + CGFloat(idx) * 44,
                            height: 180 + CGFloat(idx) * 44
                        )
                }
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Theme.Aurora.violet.opacity(0.5), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 140
                        )
                    )
                    .frame(width: 280, height: 280)
                    .blur(radius: 12)
                    .allowsHitTesting(false)

                Image("VaultLogoMark")
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 168, height: 168)
                    .shadow(color: Theme.Aurora.magenta.opacity(0.55), radius: 28, y: 14)
                    .shadow(color: Theme.Aurora.violet.opacity(0.4), radius: 40, y: 4)
            }
            .frame(height: 260)
            .accessibilityHidden(true)

            VStack(spacing: Theme.Spacing.xs) {
                Text("Vault")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                tagline
            }
        }
        .padding(.top, Theme.Spacing.xl)
    }

    private var tagline: some View {
        (Text("Your budget. Your device. ")
            .foregroundStyle(Theme.textSecondary)
         + Text("Nobody else's.")
            .foregroundStyle(Theme.textPrimary))
        .font(.title3.weight(.medium))
        .multilineTextAlignment(.center)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    // MARK: - Trust pillars

    private var trustPillars: some View {
        VStack(spacing: Theme.Spacing.sm) {
            pillar(
                symbol: "lock.fill",
                tint: Theme.Aurora.blue,
                title: "No bank credentials ever",
                subtitle: "Type it in, own it forever."
            )
            pillar(
                symbol: "iphone",
                tint: Theme.Aurora.emerald,
                title: "Your budget lives on your iPhone",
                subtitle: "Data stays on-device. Backups are yours to keep."
            )
            pillar(
                symbol: "checkmark.shield.fill",
                tint: Theme.Aurora.violet,
                title: "Subscribe or buy once.",
                subtitle: "Your choice. Same Vault either way."
            )
        }
    }

    private func pillar(symbol: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.32), tint.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 46, height: 46)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.white.opacity(0.18), lineWidth: 0.6)
                    )
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: tint.opacity(0.5), radius: 4)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .glassCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Features

    private struct Feature: Identifiable {
        let id = UUID()
        let symbol: String
        let tint: Color
        let title: String
        let detail: String
    }

    private var features: [Feature] {
        [
            Feature(symbol: "tray.full.fill",          tint: Theme.Aurora.blue,    title: "Unlimited envelopes",        detail: "Per category, payday-aligned, or one big pot."),
            Feature(symbol: "wand.and.stars",          tint: Theme.Aurora.violet,  title: "Smart entry suggestions",    detail: "Auto-fills from your most recent matching transaction."),
            Feature(symbol: "dollarsign.circle.fill",  tint: Theme.Aurora.emerald, title: "40+ currencies",             detail: "Locale-aware formatting, including JPY and KWD."),
            Feature(symbol: "externaldrive.fill",      tint: Theme.Aurora.teal,    title: "Encrypted local backups",    detail: "Export, restore, or move devices on your own terms."),
            Feature(symbol: "square.grid.2x2.fill",    tint: Theme.Aurora.blue,    title: "Home Screen widget",         detail: "Glance at your envelopes without opening the app."),
            Feature(symbol: "faceid",                  tint: Theme.Aurora.violet,  title: "Face ID lock",               detail: "Biometric gate on every cold launch."),
            Feature(symbol: "bell.badge.fill",         tint: Theme.Aurora.magenta, title: "Smart reminders",            detail: "Daily nudges, low-balance alerts, end-of-period summaries."),
            Feature(symbol: "calendar.badge.clock",    tint: Theme.Aurora.emerald, title: "Flexible reset cycles",      detail: "Monthly, weekly, biweekly, or aligned to your payday.")
        ]
    }

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Everything in Vault, unlocked")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, Theme.Spacing.xs)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: Theme.Spacing.sm),
                    GridItem(.flexible(), spacing: Theme.Spacing.sm)
                ],
                spacing: Theme.Spacing.sm
            ) {
                ForEach(features) { feature in
                    featureCard(feature)
                }
            }
        }
    }

    private func featureCard(_ feature: Feature) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [feature.tint.opacity(0.38), feature.tint.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 38, height: 38)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.white.opacity(0.18), lineWidth: 0.5)
                    )
                Image(systemName: feature.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: feature.tint.opacity(0.5), radius: 4)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(feature.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(feature.detail)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading)
        .glassCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Sticky footer (pinned payment options)

    private var hasIntroOffer: Bool {
        PaywallTierSelector.hasIntroductoryOffer(
            annual: purchase.annualProduct,
            lifetime: purchase.lifetimeProduct
        )
    }

    private var stickyFooter: some View {
        VStack(spacing: Theme.Spacing.sm) {
            scrollHintRow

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
                    .accessibilityAddTraits(.isStaticText)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            if hasIntroOffer {
                freeTrialToggle
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            tierSelector
                .padding(.horizontal, Theme.Spacing.lg)

            PrimaryActionButton(
                action: { Task { await beginPurchase() } },
                isLoading: purchase.phase == .purchasing,
                isEnabled: selectedPackageType != nil
            ) {
                HStack(spacing: 8) {
                    Text(OnboardingCopy.paywallContinueCTA)
                    Image(systemName: "arrow.right")
                        .font(.subheadline.weight(.bold))
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .accessibilityLabel(ctaAccessibilityLabel)

            HStack(spacing: Theme.Spacing.lg) {
                Button("Restore Purchase") {
                    Task { await purchase.restore(into: settings) }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.Aurora.violet)

                if allowDismissToDemo {
                    Button {
                        Haptics.tap(.light)
                        coordinator.userDismissedPaywall()
                    } label: {
                        Text(OnboardingCopy.maybeLaterCTA)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            .frame(minHeight: 36)

            #if DEBUG
            Button {
                Haptics.tap(.medium)
                settings.isPurchased = true
            } label: {
                Text("Skip paywall (debug)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Aurora.emerald)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 14)
                    .background(
                        Capsule()
                            .fill(Theme.Aurora.emerald.opacity(0.12))
                            .overlay(Capsule().stroke(Theme.Aurora.emerald.opacity(0.4), lineWidth: 0.6))
                    )
            }
            .buttonStyle(.plain)
            #endif
        }
        .padding(.top, Theme.Spacing.sm)
        .padding(.bottom, Theme.Spacing.sm)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Theme.Aurora.night.opacity(0.0),
                    Theme.Aurora.night.opacity(0.92),
                    Theme.Aurora.night
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var scrollHintRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "chevron.down")
                .font(.system(size: 12, weight: .bold))
            Text("Scroll for more")
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(.white)
        .padding(.vertical, 6)
        .padding(.horizontal, 14)
        .background(
            Capsule().fill(.ultraThinMaterial)
                .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 0.6))
        )
        .opacity(scrolledToEnd ? 0 : 1)
        .frame(height: scrolledToEnd ? 0 : 32)
        .animation(.easeInOut(duration: 0.22), value: scrolledToEnd)
        .accessibilityHidden(true)
    }

    private var freeTrialToggle: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "gift.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.Aurora.emerald)
            Toggle(isOn: $freeTrialEnabled.animation(.easeInOut(duration: 0.2))) {
                Text("Start with a free trial")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            .tint(Theme.Aurora.violet)
        }
        .glassCard(cornerRadius: Theme.Shape.buttonRadius, padding: Theme.Spacing.md)
    }

    private var tierSelector: some View {
        PaywallTierSelector(
            selection: $selectedTier,
            annual: purchase.annualProduct,
            lifetime: purchase.lifetimeProduct,
            freeTrialEnabled: freeTrialEnabled,
            productsLoaded: purchase.productsLoaded
        )
    }

    // MARK: - Helpers

    private var selectedPackageType: PackageType? {
        switch selectedTier {
        case .annual:   return purchase.annualPackage != nil ? .annual : nil
        case .lifetime: return purchase.lifetimePackage != nil ? .lifetime : nil
        }
    }

    private var ctaAccessibilityLabel: String {
        switch selectedTier {
        case .annual:
            let price = purchase.annualProduct?.localizedPriceString ?? ""
            return "Continue with yearly \(price)"
        case .lifetime:
            let price = purchase.lifetimeProduct?.localizedPriceString ?? ""
            return "Continue with lifetime \(price)"
        }
    }

    private func beginPurchase() async {
        guard let type = selectedPackageType else { return }
        await purchase.purchase(packageType: type, into: settings)
    }
}

// MARK: - PreferenceKey

private struct BottomSentinelKey: PreferenceKey {
    static var defaultValue: Bool = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}
