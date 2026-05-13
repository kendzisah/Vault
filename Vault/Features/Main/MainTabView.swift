import SwiftUI

// §7 IA — three tabs. Mounts the demo banner and coachmark overlay when needed.
struct MainTabView: View {
    @Environment(AppSettings.self) private var settings

    @State private var selection: Tab = .dashboard

    enum Tab { case dashboard, envelopes, settings }

    var body: some View {
        VStack(spacing: 0) {
            if settings.demoModeActive {
                DemoBannerView()
            }
            tabs
        }
        .overlay(alignment: .center) {
            if !settings.hasSeenCoachmarks && selection == .dashboard {
                CoachmarkOverlay()
                    .ignoresSafeArea()
            }
        }
    }

    private var tabs: some View {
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
