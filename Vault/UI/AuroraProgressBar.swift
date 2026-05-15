import SwiftUI

// Custom progress bar with a gradient-filled capsule on a glass track, plus
// a thin top-edge inner highlight. Replaces ProgressView(.linear).
struct AuroraProgressBar: View {

    /// 0.0 ... 1.0+. Values > 1.0 cap visually at full fill; status color
    /// communicates the overshoot.
    let value: Double
    var tint: Color = Theme.primary
    var status: EnvelopeStatus? = nil
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let clamped = max(0, min(value, 1.0))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: height)
                Capsule()
                    .fill(fillGradient)
                    .frame(width: max(geo.size.width * clamped, clamped > 0 ? height : 0), height: height)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.35), lineWidth: 0.6)
                            .blendMode(.plusLighter)
                    )
                    .shadow(color: tint.opacity(0.6), radius: 6, y: 2)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: value)
    }

    private var fillGradient: LinearGradient {
        let endColor: Color = {
            guard let status else { return tint }
            switch status {
            case .onTrack:   return Theme.success
            case .nearLimit: return Theme.warning
            case .overspent: return Theme.danger
            }
        }()
        return LinearGradient(
            colors: [tint, endColor],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

#Preview {
    VStack(spacing: 24) {
        AuroraProgressBar(value: 0.3, tint: Theme.envelopeColors[0], status: .onTrack)
        AuroraProgressBar(value: 0.7, tint: Theme.envelopeColors[2], status: .nearLimit)
        AuroraProgressBar(value: 1.0, tint: Theme.envelopeColors[5], status: .overspent)
    }
    .padding(40)
    .background(Theme.Aurora.night)
}
