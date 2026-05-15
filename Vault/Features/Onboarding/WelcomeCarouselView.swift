import SwiftUI

// §5.1 — three-slide carousel with persistent CTAs visible from any slide.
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
              tint: Theme.Aurora.violet),
        .init(headline: OnboardingCopy.welcomeSlide2Headline,
              body: OnboardingCopy.welcomeSlide2Body,
              symbol: "iphone",
              tint: Theme.Aurora.emerald),
        .init(headline: OnboardingCopy.welcomeSlide3Headline,
              body: OnboardingCopy.welcomeSlide3Body,
              symbol: "lock.rotation",
              tint: Theme.Aurora.magenta)
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $slide) {
                ForEach(slides.indices, id: \.self) { i in
                    slideView(slides[i], index: i)
                        .tag(i)
                        .accessibilityElement(children: .combine)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(maxHeight: .infinity)

            VStack(spacing: Theme.Spacing.sm) {
                PrimaryActionButton(action: {
                    coordinator.advance()
                }) {
                    Text("Get Started")
                }
                .accessibilityHint("Continue to set up your budget.")

                SecondaryActionButton(action: {
                    host.switchToDemo()
                    coordinator.enterDemo()
                }) {
                    Text(OnboardingCopy.demoCTA)
                }
                .accessibilityHint("Try Vault with a sample budget.")

                Button {
                    Task {
                        await purchase.restore(into: settings)
                    }
                } label: {
                    Text(OnboardingCopy.restoreCTA)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: 44)
                }
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.lg)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: slide)
    }

    private func slideView(_ slide: Slide, index: Int) -> some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer(minLength: Theme.Spacing.md)
            ZStack {
                if index == 0 {
                    MockupBackdrop()
                        .frame(width: 340, height: 280)
                }

                RadialGradient(
                    colors: [slide.tint.opacity(0.35), .clear],
                    center: .center,
                    startRadius: 30,
                    endRadius: 180
                )
                .frame(width: 280, height: 280)
                .blendMode(.plusLighter)

                if index == 0 {
                    Image("VaultLogoMark")
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 168, height: 168)
                        .shadow(color: slide.tint.opacity(0.6), radius: 28, y: 14)
                } else {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(colors: [slide.tint, slide.tint.opacity(0.5)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .frame(width: 140, height: 140)
                            .overlay(
                                Circle().stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                            )
                            .shadow(color: slide.tint.opacity(0.55), radius: 28, y: 14)
                        Image(systemName: slide.symbol)
                            .font(.system(size: 64, weight: .semibold))
                            .foregroundStyle(.white)
                            .shadow(color: slide.tint.opacity(0.7), radius: 8)
                    }
                }
            }
            .accessibilityHidden(true)

            VStack(spacing: Theme.Spacing.sm) {
                Text(slide.headline)
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                Text(slide.body)
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Theme.Spacing.lg)

            Spacer(minLength: Theme.Spacing.md)
        }
    }
}

// Three tilted glass envelope-chip mockups behind the slide-1 hero.
private struct MockupBackdrop: View {
    var body: some View {
        ZStack {
            chip(icon: "cart.fill",   name: "Groceries", amount: "$240",   tint: Theme.envelopeColors[1])
                .rotationEffect(.degrees(-8))
                .offset(x: -110, y: -100)
            chip(icon: "house.fill",  name: "Rent",      amount: "$1,800", tint: Theme.envelopeColors[2])
                .rotationEffect(.degrees(12))
                .offset(x: 102, y: -10)
            chip(icon: "fork.knife",  name: "Dining",    amount: "$85",    tint: Theme.envelopeColors[3])
                .rotationEffect(.degrees(-4))
                .offset(x: -90, y: 96)
        }
        .opacity(0.85)
        .blur(radius: 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func chip(icon: String, name: String, amount: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [tint, tint.opacity(0.6)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 30, height: 30)
                    .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 0.6))
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(amount)
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 148)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 0.6)
        )
        .shadow(color: .black.opacity(0.3), radius: 14, y: 8)
    }
}
