import SwiftUI

// §12.5 anatomy 7 — horizontally scrolling envelope chips with glass treatment.
// Soft fade on both edges so cut-off chips read as "scroll for more" instead
// of "broken layout."
struct EnvelopeChipStrip: View {

    let envelopes: [Envelope]
    @Binding var selection: Envelope?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.sm) {
                ForEach(envelopes) { envelope in
                    chip(for: envelope)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
        .mask(
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [.clear, .black],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 18)
                Rectangle().fill(.black)
                LinearGradient(
                    colors: [.black, .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 28)
            }
        )
    }

    private func chip(for envelope: Envelope) -> some View {
        let selected = selection?.id == envelope.id
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return Button {
            selection = envelope
            Haptics.tap(.light)
        } label: {
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(colors: [color, color.opacity(0.7)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 22, height: 22)
                        .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 0.5))
                    Image(systemName: envelope.icon)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Text(envelope.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(background(selected: selected, color: color))
            .overlay(
                Capsule().stroke(
                    selected ? Color.white.opacity(0.35) : Color.white.opacity(0.12),
                    lineWidth: 0.75
                )
            )
            .shadow(color: selected ? color.opacity(0.4) : .clear, radius: 10, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(envelope.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func background(selected: Bool, color: Color) -> some View {
        if selected {
            Capsule().fill(
                LinearGradient(colors: [color.opacity(0.85), color.opacity(0.55)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
        } else {
            Capsule().fill(.ultraThinMaterial)
        }
    }
}
