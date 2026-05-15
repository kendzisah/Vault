import SwiftUI

// §5.10 — guided tooltip tour. 5 steps. Renders as a dimmed overlay.
struct CoachmarkOverlay: View {

    @Environment(AppSettings.self) private var settings

    @State private var index: Int = 0

    var body: some View {
        let total = OnboardingCopy.coachmarks.count
        let copy = OnboardingCopy.coachmarks[index].copy

        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: Theme.Spacing.md) {
                Spacer()

                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    HStack {
                        Text("Quick tour")
                            .font(.caption.weight(.semibold))
                            .tracking(0.6)
                            .textCase(.uppercase)
                            .foregroundStyle(Theme.Aurora.violet)
                        Spacer()
                        Text("\(index + 1) / \(total)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text(copy)
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    PrimaryActionButton(action: {
                        if index + 1 < total {
                            index += 1
                        } else {
                            settings.hasSeenCoachmarks = true
                        }
                    }) {
                        Text(index + 1 < total ? "Got it" : "Done")
                    }
                    Button {
                        settings.hasSeenCoachmarks = true
                    } label: {
                        Text("Skip tour")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .glassCard(padding: Theme.Spacing.lg)
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.xl * 1.5)
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.18), value: index)
    }
}
