import SwiftUI
import LocalAuthentication

// §5.8 — opt in to Face ID app lock.
struct FaceIDOptInView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator

    @State private var isOn = false
    @State private var capable = true
    @State private var errorMessage: String?

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.faceIDTitle,
            subtitle: OnboardingCopy.faceIDSubtitle,
            totalSteps: 6,
            currentStep: 4,
            canGoBack: false,
            onSkip: { coordinator.skip() },
            primaryTitle: "Continue",
            primaryEnabled: true,
            onPrimary: { coordinator.advance() }
        ) {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                Toggle(isOn: $isOn) {
                    HStack(spacing: Theme.Spacing.sm) {
                        Image(systemName: "faceid")
                            .foregroundStyle(Theme.primary)
                        Text(OnboardingCopy.faceIDToggle)
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
                .disabled(!capable)
                .tint(Theme.primary)
                .padding(Theme.Spacing.md)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
                .onChange(of: isOn) { _, newValue in
                    if newValue { request() } else { settings.appLockEnabled = false }
                }

                if !capable {
                    Text(OnboardingCopy.faceIDUnavailable)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(Theme.danger)
                }
            }
        }
        .onAppear { detectCapability() }
    }

    private func detectCapability() {
        let ctx = LAContext()
        var error: NSError?
        capable = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        isOn = settings.appLockEnabled && capable
    }

    private func request() {
        let ctx = LAContext()
        ctx.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Confirm Face ID to lock Vault."
        ) { ok, err in
            Task { @MainActor in
                if ok {
                    settings.appLockEnabled = true
                    errorMessage = nil
                } else {
                    isOn = false
                    settings.appLockEnabled = false
                    errorMessage = err?.localizedDescription
                }
            }
        }
    }
}
