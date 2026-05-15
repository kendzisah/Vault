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
        ZStack {
            AuroraBackdrop().ignoresSafeArea()
            VStack(spacing: Theme.Spacing.lg) {
                Image("VaultLogoMark")
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 140, height: 140)
                    .shadow(color: Theme.Aurora.violet.opacity(0.55), radius: 24, y: 12)

                VStack(spacing: 6) {
                    Image(systemName: "faceid")
                        .font(.system(size: 40))
                        .foregroundStyle(.white)
                        .shadow(color: Theme.Aurora.violet.opacity(0.6), radius: 8)
                    Text("Vault is locked")
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Theme.danger)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Theme.Spacing.lg)
                }
                PrimaryActionButton(action: authenticate, isEnabled: !prompting) {
                    Text("Unlock")
                }
                .frame(maxWidth: 220)
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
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
