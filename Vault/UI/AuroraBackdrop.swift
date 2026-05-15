import SwiftUI

// Animated northern-lights backdrop. Three large radial gradient curtains
// drift in a slow sine loop driven by a single TimelineView. Curtains use
// multi-stop alpha gradients so the bright core is unmistakable while still
// fading cleanly into the night sky.
struct AuroraBackdrop: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// Intensity multiplier — 1.0 default.
    var intensity: Double = 1.0

    var body: some View {
        if reduceTransparency {
            Theme.Aurora.night
        } else {
            GeometryReader { geo in
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                    ZStack {
                        Theme.Aurora.night

                        curtain(
                            color: Theme.Aurora.emerald,
                            x: geo.size.width * 0.14 + drift(t, 0.0, geo.size.width * 0.08),
                            y: geo.size.height * 0.18 + drift(t, 1.7, geo.size.height * 0.05),
                            radius: max(geo.size.width, geo.size.height) * 0.6,
                            alpha: 0.95 * intensity
                        )

                        curtain(
                            color: Theme.Aurora.magenta,
                            x: geo.size.width * 0.9 + drift(t, 2.3, geo.size.width * 0.07),
                            y: geo.size.height * 0.2 + drift(t, 3.1, geo.size.height * 0.06),
                            radius: max(geo.size.width, geo.size.height) * 0.55,
                            alpha: 0.9 * intensity
                        )

                        curtain(
                            color: Theme.Aurora.violet,
                            x: geo.size.width * 0.5 + drift(t, 4.4, geo.size.width * 0.1),
                            y: geo.size.height * 0.55 + drift(t, 5.0, geo.size.height * 0.06),
                            radius: max(geo.size.width, geo.size.height) * 0.7,
                            alpha: 1.0 * intensity
                        )

                        curtain(
                            color: Theme.Aurora.teal,
                            x: geo.size.width * 0.25 + drift(t, 6.2, geo.size.width * 0.06),
                            y: geo.size.height * 0.9 + drift(t, 7.4, geo.size.height * 0.04),
                            radius: max(geo.size.width, geo.size.height) * 0.55,
                            alpha: 0.8 * intensity
                        )

                        // Soft top and bottom dimming so the brightest curtain
                        // centers don't blow out the safe-area edges.
                        LinearGradient(
                            colors: [
                                Theme.Aurora.nightDeep.opacity(0.35),
                                .clear,
                                .clear,
                                Theme.Aurora.nightDeep.opacity(0.5)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .allowsHitTesting(false)
                    }
                }
            }
        }
    }

    private func curtain(color: Color, x: CGFloat, y: CGFloat, radius: CGFloat, alpha: Double) -> some View {
        RadialGradient(
            stops: [
                .init(color: color.opacity(alpha),         location: 0.0),
                .init(color: color.opacity(alpha * 0.55),  location: 0.35),
                .init(color: color.opacity(alpha * 0.15),  location: 0.7),
                .init(color: color.opacity(0),             location: 1.0)
            ],
            center: .center,
            startRadius: 0,
            endRadius: radius
        )
        .frame(width: radius * 2, height: radius * 2)
        .position(x: x, y: y)
        .allowsHitTesting(false)
    }

    private func drift(_ t: TimeInterval, _ phase: Double, _ amplitude: CGFloat) -> CGFloat {
        let omega = (2.0 * .pi) / 16.0
        return CGFloat(sin(t * omega + phase)) * amplitude
    }
}

#Preview {
    AuroraBackdrop().ignoresSafeArea()
}
