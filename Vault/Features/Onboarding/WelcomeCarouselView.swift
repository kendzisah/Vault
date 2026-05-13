import SwiftUI

// §5.1 — three-slide carousel with persistent CTAs visible from any slide.
// Skip top-right routes straight to paywall step.
struct WelcomeCarouselView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase
    @Environment(OnboardingCoordinator.self) private var coordinator
    @Environment(ModelContainerHost.self) private var host
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var slide: Int = 0

    private struct Slide {
        let headline: String
        let body: String
        let symbol: String
        let tint: Color
    }

    private let slides: [Slide] = [
        .init(headline: OnboardingCopy.welcomeSlide1Headline,
              body: OnboardingCopy.welcomeSlide1Body,
              symbol: "lock.shield.fill",
              tint: Theme.primary),
        .init(headline: OnboardingCopy.welcomeSlide2Headline,
              body: OnboardingCopy.welcomeSlide2Body,
              symbol: "wifi.slash",
              tint: Theme.success),
        .init(headline: OnboardingCopy.welcomeSlide3Headline,
              body: OnboardingCopy.welcomeSlide3Body,
              symbol: "lock.rotation",
              tint: Theme.warning)
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button {
                    Haptics.tap(.light)
                    coordinator.goToPaywallStep()
                } label: {
                    Text(OnboardingCopy.skipLabel)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: Theme.Shape.minTapTarget)
                        .padding(.horizontal, Theme.Spacing.md)
                }
                .accessibilityHint("Skip directly to the paywall.")
            }

            TabView(selection: $slide) {
                ForEach(slides.indices, id: \.self) { i in
                    slideView(slides[i])
                        .tag(i)
                        .accessibilityElement(children: .combine)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(maxHeight: .infinity)

            VStack(spacing: Theme.Spacing.sm) {
                Button {
                    Haptics.tap(.medium)
                    coordinator.goToPaywallStep()
                } label: {
                    Text(OnboardingCopy.unlockCTA)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Theme.primary, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
                }
                .accessibilityHint("Open the paywall to purchase Vault.")

                Button {
                    Haptics.tap(.light)
                    host.switchToDemo()
                    coordinator.enterDemo()
                } label: {
                    Text(OnboardingCopy.demoCTA)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.primary)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(
                            Theme.primaryLight,
                            in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius)
                        )
                }
                .accessibilityHint("Try Vault with a sample budget.")

                Button {
                    Task {
                        await purchase.restore(into: settings)
                    }
                } label: {
                    Text(OnboardingCopy.restoreCTA)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: 44)
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.lg)
        }
        .background(Theme.background.ignoresSafeArea())
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: slide)
    }

    private func slideView(_ slide: Slide) -> some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer(minLength: Theme.Spacing.xl)
            ZStack {
                Circle()
                    .stroke(slide.tint.opacity(0.12), style: .init(lineWidth: 1, dash: [4, 4]))
                    .frame(width: 196, height: 196)
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(
                        colors: [slide.tint, slide.tint.opacity(0.78)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: 120, height: 120)
                    .overlay {
                        Image(systemName: slide.symbol)
                            .font(.system(size: 56, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .shadow(color: slide.tint.opacity(0.35), radius: 24, y: 12)
            }
            .accessibilityHidden(true)

            VStack(spacing: Theme.Spacing.sm) {
                Text(slide.headline)
                    .font(.title.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                Text(slide.body)
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Theme.Spacing.lg)

            Spacer(minLength: Theme.Spacing.xl)
        }
    }
}
