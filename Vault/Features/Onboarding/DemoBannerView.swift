import SwiftUI

// §5.11 — sticky top banner shown while demo mode is active.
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
                Text(OnboardingCopy.demoBannerLabel)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: "chevron.right")
            }
            .foregroundStyle(.white)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .frame(maxWidth: .infinity)
            .background(Theme.warning)
        }
        .buttonStyle(.plain)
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
