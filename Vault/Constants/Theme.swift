import SwiftUI

enum Theme {

    // §6.1 surfaces. Aurora glass aesthetic — the backdrop is built from the
    // aurora palette, and "surfaces" are frosted glass driven by the
    // `.glassCard()` modifier, not solid fills.
    static let background     = Color(.systemBackground)   // unused in aurora flow
    static let surface        = Color(.secondarySystemBackground)  // legacy
    static let surfaceAlt     = Color(.tertiarySystemBackground)   // legacy

    // §6.1 brand + status — desaturated for cleaner reads on the dark glass.
    static let primary        = Color(hex: 0x2563EB)
    static let primaryLight   = Color(hex: 0xEFF6FF)
    static let success        = Color(hex: 0x22D08A)  // brighter on dark
    static let warning        = Color(hex: 0xF5B042)
    static let danger         = Color(hex: 0xF26161)

    // §6.1 text + chrome — primarily white-on-dark in the aurora system.
    static let textPrimary    = Color.white.opacity(0.95)
    static let textSecondary  = Color.white.opacity(0.65)
    static let textTertiary   = Color.white.opacity(0.42)
    static let separator      = Color.white.opacity(0.10)

    // §6.2 envelope palette — slightly brightened from the original set so
    // colored discs/badges pop against the deep aurora backdrop.
    static let envelopeColors: [Color] = [
        Color(hex: 0x3B82F6), // blue
        Color(hex: 0x22D08A), // green
        Color(hex: 0xA855F7), // purple
        Color(hex: 0xF97316), // orange
        Color(hex: 0x06B6D4), // cyan
        Color(hex: 0xF26161), // red
        Color(hex: 0xEAB308), // yellow
        Color(hex: 0xEC4899), // pink
        Color(hex: 0x6366F1), // indigo
        Color(hex: 0x10B981)  // emerald
    ]

    static let envelopeColorHexes: [String] = [
        "#3B82F6", "#22D08A", "#A855F7", "#F97316", "#06B6D4",
        "#F26161", "#EAB308", "#EC4899", "#6366F1", "#10B981"
    ]

    // §6.3 spacing
    enum Spacing {
        static let xs: CGFloat  = 4
        static let sm: CGFloat  = 8
        static let md: CGFloat  = 16
        static let lg: CGFloat  = 24
        static let xl: CGFloat  = 32
        static let xxl: CGFloat = 48
    }

    // §6.4 shape
    enum Shape {
        static let cardRadius: CGFloat   = 20
        static let buttonRadius: CGFloat = 14
        static let chipRadius: CGFloat   = 10
        static let minTapTarget: CGFloat = 44
    }

    // §6.5 aurora glass palette — used by AuroraBackdrop, glassCard, and the
    // aurora gradient that drives CTAs and progress bars.
    enum Aurora {
        static let night     = Color(hex: 0x0A0E1A)
        static let nightDeep = Color(hex: 0x05080F)
        static let emerald   = Color(hex: 0x1AE3A0)
        static let teal      = Color(hex: 0x34D6CD)
        static let violet    = Color(hex: 0x7B68FF)
        static let magenta   = Color(hex: 0xFF5BA8)
        static let blue      = Color(hex: 0x5BB8FF)

        static let glassStroke    = Color.white.opacity(0.18)
        static let glassHighlight = Color.white.opacity(0.14)
        static let glassFillFallback = Color.white.opacity(0.06)
    }

    // §6.6 gradient kit
    enum Gradient {
        static let aurora = LinearGradient(
            colors: [Aurora.emerald, Aurora.violet, Aurora.magenta],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        static let auroraSoft = LinearGradient(
            colors: [Aurora.violet.opacity(0.85), Aurora.magenta.opacity(0.7)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        static let auroraButton = LinearGradient(
            colors: [Aurora.blue, Aurora.violet],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // §13.4 status threshold colors
    static func color(for status: EnvelopeStatus) -> Color {
        switch status {
        case .onTrack:    return success
        case .nearLimit:  return warning
        case .overspent:  return danger
        }
    }
}

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >>  8) & 0xFF) / 255.0
        let b = Double( hex        & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }

    init?(hexString: String) {
        var s = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(hex: v)
    }
}
