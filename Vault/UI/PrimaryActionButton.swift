import SwiftUI

// Aurora-gradient primary CTA. Replaces the ad-hoc `.background(Theme.primary)`
// button recipes scattered across the paywall and onboarding flows.
struct PrimaryActionButton<Label: View>: View {

    let action: () -> Void
    var isLoading: Bool = false
    var isEnabled: Bool = true
    @ViewBuilder var label: () -> Label

    var body: some View {
        Button {
            Haptics.tap(.medium)
            action()
        } label: {
            ZStack {
                if isLoading {
                    HStack(spacing: 10) {
                        ProgressView().controlSize(.small).tint(.white)
                        Text("Processing…")
                    }
                } else {
                    label()
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(AuroraPrimaryButtonStyle(isEnabled: isEnabled))
        .disabled(!isEnabled || isLoading)
    }
}

private struct AuroraPrimaryButtonStyle: ButtonStyle {
    let isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 0.75)
            )
            .shadow(color: Theme.Aurora.violet.opacity(isEnabled ? 0.5 : 0.0), radius: 22, y: 12)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(isEnabled ? 1.0 : 0.55)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }

    @ViewBuilder
    private var background: some View {
        RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous)
            .fill(Theme.Gradient.auroraButton)
            .overlay(
                LinearGradient(
                    colors: [Color.white.opacity(0.22), .clear],
                    startPoint: .top,
                    endPoint: .center
                )
                .clipShape(RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous))
                .blendMode(.plusLighter)
            )
    }
}

// Glass-style secondary action (e.g. "Try Demo", "Restore").
struct SecondaryActionButton<Label: View>: View {

    let action: () -> Void
    @ViewBuilder var label: () -> Label

    var body: some View {
        Button {
            Haptics.tap(.light)
            action()
        } label: {
            label()
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(SecondaryGlassButtonStyle())
    }
}

private struct SecondaryGlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 0.75)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
