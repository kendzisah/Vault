import SwiftUI

// §7 IA — three tabs.
struct MainTabView: View {
    @State private var selection: Tab = .dashboard

    enum Tab { case dashboard, envelopes, settings }

    var body: some View {
        TabView(selection: $selection) {
            DashboardView()
                .tabItem {
                    Label("Overview", systemImage: "chart.pie.fill")
                }
                .tag(Tab.dashboard)

            EnvelopeListView()
                .tabItem {
                    Label("Envelopes", systemImage: "tray.full.fill")
                }
                .tag(Tab.envelopes)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(Tab.settings)
        }
        .tint(Theme.primary)
        .onChange(of: selection) { _, _ in
            Haptics.tap(.light)
        }
    }
}
