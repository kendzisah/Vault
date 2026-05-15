import SwiftUI

// Floating glass tab bar — capsule pill, frosted material, aurora-gradient
// selection indicator. Sits above the safe-area on top of the screen
// contents (the screens beneath should account for the inset).
struct GlassTabBar<Tab: Hashable>: View {

    struct Item: Identifiable {
        let id: Tab
        let label: String
        let symbol: String
    }

    @Binding var selection: Tab
    let items: [Item]

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items) { item in
                tabButton(item)
            }
        }
        .padding(6)
        .background(background)
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 0.75)
        )
        .shadow(color: .black.opacity(0.4), radius: 24, y: 12)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    @ViewBuilder
    private func tabButton(_ item: Item) -> some View {
        let isSelected = selection == item.id
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) {
                selection = item.id
            }
            Haptics.tap(.light)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.symbol)
                    .font(.system(size: 16, weight: .semibold))
                if isSelected {
                    Text(item.label)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.55))
            .padding(.vertical, 10)
            .padding(.horizontal, isSelected ? 18 : 14)
            .frame(maxWidth: isSelected ? .infinity : nil)
            .background(
                Group {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(Theme.Gradient.auroraButton)
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(Color.white.opacity(0.28), lineWidth: 0.75)
                            )
                            .shadow(color: Theme.Aurora.violet.opacity(0.5), radius: 14, y: 6)
                    }
                }
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.label)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : [.isButton])
    }

    @ViewBuilder
    private var background: some View {
        let shape = Capsule(style: .continuous)
        if reduceTransparency {
            shape.fill(Theme.Aurora.glassFillFallback)
        } else {
            shape.fill(.ultraThinMaterial)
        }
    }
}
