import UIKit

// §6.7 — central wrapper. UIImpactFeedbackGenerator is MainActor-isolated, so
// Haptics is too — every caller is already on the main thread for SwiftUI.
@MainActor
enum Haptics {

    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        let g = UIImpactFeedbackGenerator(style: style)
        g.prepare()
        g.impactOccurred()
    }

    static func success() {
        let g = UINotificationFeedbackGenerator()
        g.prepare()
        g.notificationOccurred(.success)
    }

    static func warning() {
        let g = UINotificationFeedbackGenerator()
        g.prepare()
        g.notificationOccurred(.warning)
    }

    // §6.7 — transaction save fires medium then success.
    static func transactionSaved() {
        tap(.medium)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 50_000_000)
            success()
        }
    }
}
