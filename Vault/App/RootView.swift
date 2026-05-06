import SwiftUI

// §7 root — paywall when not purchased; main tabs otherwise.
struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if settings.isPurchased {
                MainTabView()
                    .transition(.opacity)
            } else {
                PaywallView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: settings.isPurchased)
    }
}
