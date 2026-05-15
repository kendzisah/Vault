import SwiftUI

// Frosted-glass surface modifier. Material + hairline edge stroke + top
// highlight + soft drop shadow. Falls back to a low-opacity white fill
// under Reduce Transparency.
extension View {
    func glassCard(cornerRadius: CGFloat = Theme.Shape.cardRadius, padding: CGFloat? = nil) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

private struct GlassCardModifier: ViewModifier {

    let cornerRadius: CGFloat
    let padding: CGFloat?

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .padding(padding ?? Theme.Spacing.md)
            .background(background)
            .overlay(stroke)
            .overlay(topHighlight, alignment: .top)
            .shadow(color: .black.opacity(0.35), radius: 22, y: 14)
    }

    @ViewBuilder
    private var background: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if reduceTransparency {
            shape.fill(Theme.Aurora.glassFillFallback)
        } else {
            shape.fill(.ultraThinMaterial)
        }
    }

    private var stroke: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.22),
                        Color.white.opacity(0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.75
            )
    }

    @ViewBuilder
    private var topHighlight: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .trim(from: 0.0, to: 0.5)
            .stroke(Theme.Aurora.glassHighlight, lineWidth: 1)
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
    }
}
