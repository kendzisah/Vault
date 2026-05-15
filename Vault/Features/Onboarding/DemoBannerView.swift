import SwiftUI

// §5.11 — sticky banner shown while demo mode is active. Glass capsule
// that matches the floating tab bar's inset for visual cohesion.
struct DemoBannerView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator
    @Environment(ModelContainerHost.self) private var host

    @State private var confirming = false

    var body: some View {
        Button {
            Haptics.tap(.light)
            confirming = true
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.white)
                    .font(.subheadline.weight(.semibold))
                Text(OnboardingCopy.demoBannerLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.white.opacity(0.75))
                    .font(.footnote.weight(.bold))
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 11)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.warning.opacity(0.85),
                                Theme.Aurora.magenta.opacity(0.85)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.28), lineWidth: 0.75)
            )
            .shadow(color: Theme.Aurora.magenta.opacity(0.4), radius: 16, y: 8)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.bottom, 6)
        .accessibilityLabel(OnboardingCopy.demoBannerLabel)
        .confirmationDialog(
            OnboardingCopy.demoExitTitle,
            isPresented: $confirming,
            titleVisibility: .visible
        ) {
            Button(OnboardingCopy.demoExitConfirm, role: .destructive) {
                exitDemo()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(OnboardingCopy.demoExitMessage)
        }
    }

    private func exitDemo() {
        host.switchToReal()
        coordinator.exitDemoToPaywall()
    }
}
