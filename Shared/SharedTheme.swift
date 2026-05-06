import SwiftUI

// Subset of Theme used by both targets. Kept tiny: just the status colors and
// envelope palette lookup so the widget can render without importing the main
// app target. Full Theme lives in Vault/Constants/Theme.swift.
enum SharedTheme {
    static let success    = Color(red: 0x16/255.0, green: 0xA3/255.0, blue: 0x4A/255.0)
    static let warning    = Color(red: 0xD9/255.0, green: 0x77/255.0, blue: 0x06/255.0)
    static let danger     = Color(red: 0xDC/255.0, green: 0x26/255.0, blue: 0x26/255.0)
    static let primary    = Color(red: 0x25/255.0, green: 0x63/255.0, blue: 0xEB/255.0)
    static let surface    = Color(.secondarySystemBackground)
    static let background = Color(.systemBackground)
}
