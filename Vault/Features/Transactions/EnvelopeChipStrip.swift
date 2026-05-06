import SwiftUI

// §12.5 anatomy 7 — horizontally scrolling envelope chips.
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
        }
    }

    private func chip(for envelope: Envelope) -> some View {
        let selected = selection?.id == envelope.id
        let color = Color(hexString: envelope.colorHex) ?? Theme.primary
        return Button {
            selection = envelope
            Haptics.tap(.light)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: envelope.icon)
                    .font(.caption)
                Text(envelope.name)
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(selected ? Color.white : color)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(
                Capsule()
                    .fill(selected ? color : color.opacity(0.12))
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(envelope.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
