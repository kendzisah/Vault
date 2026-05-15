import SwiftUI

// §7 IA — three "tabs" implemented as a switch + GlassTabBar overlay so the
// chrome can be a floating frosted capsule above the safe area.
struct MainTabView: View {
    @Environment(AppSettings.self) private var settings

    @State private var selection: Tab = .dashboard

    enum Tab: Hashable { case dashboard, envelopes, settings }

    private let items: [GlassTabBar<Tab>.Item] = [
        .init(id: .dashboard, label: "Overview",  symbol: "chart.pie.fill"),
        .init(id: .envelopes, label: "Envelopes", symbol: "tray.full.fill"),
        .init(id: .settings,  label: "Settings",  symbol: "gearshape.fill")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            content
            VStack(spacing: 0) {
                if settings.demoModeActive {
                    DemoBannerView()
                }
                GlassTabBar(selection: $selection, items: items)
                    .padding(.bottom, 8)
            }
            // Float the chrome at the actual bottom edge — don't let the
            // system keyboard inset (lingering after a sheet dismisses) push
            // the tab bar mid-screen.
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .overlay(alignment: .center) {
            if !settings.hasSeenCoachmarks && selection == .dashboard {
                CoachmarkOverlay()
                    .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch selection {
        case .dashboard: DashboardView()
        case .envelopes: EnvelopeListView()
        case .settings:  SettingsView()
        }
    }
}
