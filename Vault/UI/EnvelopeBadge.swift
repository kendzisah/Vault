import SwiftUI

// Refined envelope mark — replaces the flat solid-color circle + white SF
// Symbol pattern. Layered gradient ring + glass overlay + inner highlight +
// glowing icon.
struct EnvelopeBadge: View {

    let symbol: String
    let tint: Color
    var size: CGFloat = 44

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            // Outer gradient ring
            Circle()
                .fill(
                    LinearGradient(
                        colors: [tint, tint.opacity(0.62)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)

            // Soft top half-glass overlay
            if !reduceTransparency {
                Circle()
                    .fill(.ultraThinMaterial.opacity(0.45))
                    .frame(width: size, height: size)
                    .mask(
                        LinearGradient(
                            colors: [.white, .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .blendMode(.plusLighter)
            }

            // Top inner highlight
            Circle()
                .trim(from: 0.0, to: 0.5)
                .stroke(Color.white.opacity(0.45), lineWidth: 1)
                .frame(width: size - 2, height: size - 2)
                .rotationEffect(.degrees(180))
                .blendMode(.plusLighter)

            // Symbol
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.96))
                .shadow(color: tint.opacity(0.6), radius: 4, y: 1)
        }
        .overlay(
            Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.6)
        )
        .shadow(color: tint.opacity(0.35), radius: 8, y: 4)
    }
}

#Preview {
    HStack(spacing: 16) {
        EnvelopeBadge(symbol: "cart.fill", tint: Theme.envelopeColors[1])
        EnvelopeBadge(symbol: "house.fill", tint: Theme.envelopeColors[2], size: 56)
        EnvelopeBadge(symbol: "fork.knife", tint: Theme.envelopeColors[3], size: 32)
    }
    .padding(40)
    .background(Theme.Aurora.night)
}
