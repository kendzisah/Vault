import SwiftUI

// §5.4 — wraps CurrencyPickerView in onboarding chrome and uses its
// onCompletion callback instead of sheet dismissal.
struct CurrencyOnboardingStep: View {

    @Environment(AppSettings.self) private var settings
    @Environment(OnboardingCoordinator.self) private var coordinator

    var body: some View {
        OnboardingChrome(
            title: OnboardingCopy.currencyTitle,
            subtitle: OnboardingCopy.currencySubtitle,
            totalSteps: 6,
            currentStep: 0,
            canGoBack: false,
            onSkip: { coordinator.skip() },
            primaryTitle: "Continue",
            primaryEnabled: true,
            onPrimary: { coordinator.advance() }
        ) {
            NavigationStack {
                CurrencyPickerView(onCompletion: { _ in
                    // No advance here; we let the user decide explicitly via Continue
                    // so the picker can preview multiple choices. The settings write
                    // already happened in CurrencyPickerView.
                })
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.hidden, for: .navigationBar)
            }
            .frame(minHeight: 380)
        }
    }
}
