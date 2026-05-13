import SwiftUI

// §5 — shared wrapper for onboarding screens. Back chevron + skip + progress dots
// + primary CTA slot. Themed.
struct OnboardingChrome<Content: View>: View {

    let title: String?
    let subtitle: String?
    let totalSteps: Int
    let currentStep: Int
    let canGoBack: Bool
    let onBack: (() -> Void)?
    let onSkip: (() -> Void)?
    let primaryTitle: String?
    let primaryEnabled: Bool
    let onPrimary: (() -> Void)?
    let secondaryTitle: String?
    let onSecondary: (() -> Void)?
    @ViewBuilder var content: () -> Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        totalSteps: Int = 0,
        currentStep: Int = 0,
        canGoBack: Bool = false,
        onBack: (() -> Void)? = nil,
        onSkip: (() -> Void)? = nil,
        primaryTitle: String? = nil,
        primaryEnabled: Bool = true,
        onPrimary: (() -> Void)? = nil,
        secondaryTitle: String? = nil,
        onSecondary: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.totalSteps = totalSteps
        self.currentStep = currentStep
        self.canGoBack = canGoBack
        self.onBack = onBack
        self.onSkip = onSkip
        self.primaryTitle = primaryTitle
        self.primaryEnabled = primaryEnabled
        self.onPrimary = onPrimary
        self.secondaryTitle = secondaryTitle
        self.onSecondary = onSecondary
        self.content = content
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    if let title {
                        Text(title)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    content()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.xl)
            }
            footer
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private var header: some View {
        HStack(alignment: .center) {
            if canGoBack, let onBack {
                Button(action: { Haptics.tap(.light); onBack() }) {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: Theme.Shape.minTapTarget, height: Theme.Shape.minTapTarget)
                }
                .accessibilityLabel("Back")
            } else {
                Color.clear.frame(width: Theme.Shape.minTapTarget, height: Theme.Shape.minTapTarget)
            }

            Spacer()

            if totalSteps > 0 {
                progressDots
            }

            Spacer()

            if let onSkip {
                Button(action: { Haptics.tap(.light); onSkip() }) {
                    Text(OnboardingCopy.skipLabel)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(minHeight: Theme.Shape.minTapTarget)
                        .padding(.horizontal, Theme.Spacing.sm)
                }
                .accessibilityHint("Skip this step.")
            } else {
                Color.clear.frame(width: Theme.Shape.minTapTarget, height: Theme.Shape.minTapTarget)
            }
        }
        .padding(.horizontal, Theme.Spacing.sm)
    }

    private var progressDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { i in
                Capsule()
                    .fill(i == currentStep ? Theme.primary : Theme.separator)
                    .frame(width: i == currentStep ? 18 : 6, height: 6)
                    .animation(.easeInOut(duration: 0.18), value: currentStep)
            }
        }
        .accessibilityLabel("Step \(currentStep + 1) of \(totalSteps)")
    }

    @ViewBuilder
    private var footer: some View {
        VStack(spacing: Theme.Spacing.sm) {
            if let primaryTitle, let onPrimary {
                Button(action: { Haptics.tap(.medium); onPrimary() }) {
                    Text(primaryTitle)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(
                            primaryEnabled ? Theme.primary : Theme.primary.opacity(0.4),
                            in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius)
                        )
                }
                .disabled(!primaryEnabled)
            }
            if let secondaryTitle, let onSecondary {
                Button(action: { Haptics.tap(.light); onSecondary() }) {
                    Text(secondaryTitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.primary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.lg)
    }
}
