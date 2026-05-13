import SwiftUI
import LocalAuthentication

// §7.5 — Face ID gate around the main app. Triggers on .active scene phase
// when settings.appLockEnabled is true.
struct AppLockGate<Content: View>: View {

    @Environment(AppSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase

    @ViewBuilder var content: () -> Content
    @State private var unlocked = false
    @State private var prompting = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            content()
                .opacity(unlocked || !settings.appLockEnabled ? 1.0 : 0.0)
                .allowsHitTesting(unlocked || !settings.appLockEnabled)

            if settings.appLockEnabled && !unlocked {
                lockSurface
            }
        }
        .onChange(of: scenePhase) { _, newValue in
            switch newValue {
            case .background, .inactive:
                if settings.appLockEnabled { unlocked = false }
            case .active:
                if settings.appLockEnabled, !unlocked { authenticate() }
            @unknown default:
                break
            }
        }
        .onAppear {
            if settings.appLockEnabled, !unlocked { authenticate() }
            else if !settings.appLockEnabled { unlocked = true }
        }
        .onChange(of: settings.appLockEnabled) { _, isOn in
            if !isOn { unlocked = true }
        }
    }

    private var lockSurface: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Image(systemName: "faceid")
                .font(.system(size: 64))
                .foregroundStyle(Theme.primary)
            Text("Vault is locked")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.lg)
            }
            Button {
                authenticate()
            } label: {
                Text("Unlock")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(minWidth: 160, minHeight: 50)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
            }
            .disabled(prompting)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }

    private func authenticate() {
        guard !prompting else { return }
        prompting = true
        let ctx = LAContext()
        var policyError: NSError?
        let policy: LAPolicy = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &policyError)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        ctx.evaluatePolicy(policy, localizedReason: "Unlock Vault") { ok, err in
            Task { @MainActor in
                prompting = false
                if ok {
                    unlocked = true
                    errorMessage = nil
                } else {
                    errorMessage = err?.localizedDescription
                }
            }
        }
    }
}
