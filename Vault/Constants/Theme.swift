import SwiftUI

enum Theme {

    // §6.1 surfaces
    static let background     = Color(.systemBackground)
    static let surface        = Color(.secondarySystemBackground)
    static let surfaceAlt     = Color(.tertiarySystemBackground)

    // §6.1 brand + status
    static let primary        = Color(hex: 0x2563EB)
    static let primaryLight   = Color(hex: 0xEFF6FF)
    static let success        = Color(hex: 0x16A34A)
    static let warning        = Color(hex: 0xD97706)
    static let danger         = Color(hex: 0xDC2626)

    // §6.1 text + chrome
    static let textPrimary    = Color(.label)
    static let textSecondary  = Color(.secondaryLabel)
    static let separator      = Color(.separator)

    // §6.2 envelope palette — order matters; sortOrder defaults rotate through this
    static let envelopeColors: [Color] = [
        Color(hex: 0x2563EB), // blue
        Color(hex: 0x16A34A), // green
        Color(hex: 0x9333EA), // purple
        Color(hex: 0xEA580C), // orange
        Color(hex: 0x0891B2), // teal
        Color(hex: 0xDC2626), // red
        Color(hex: 0xCA8A04), // yellow
        Color(hex: 0xDB2777), // pink
        Color(hex: 0x4F46E5), // indigo
        Color(hex: 0x059669)  // emerald
    ]

    static let envelopeColorHexes: [String] = [
        "#2563EB", "#16A34A", "#9333EA", "#EA580C", "#0891B2",
        "#DC2626", "#CA8A04", "#DB2777", "#4F46E5", "#059669"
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
        static let cardRadius: CGFloat   = 16
        static let buttonRadius: CGFloat = 12
        static let chipRadius: CGFloat   = 8
        static let minTapTarget: CGFloat = 44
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
