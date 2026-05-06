import SwiftUI
import WidgetKit

struct VaultWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: VaultWidgetEntry

    var body: some View {
        if let payload = entry.payload {
            switch family {
            case .systemMedium:  medium(payload)
            default:             small(payload)
            }
        } else {
            placeholder
        }
    }

    // MARK: - Layouts

    private func small(_ p: SnapshotPayload) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(p.monthLabel)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(formatted(p.totalLeft))
                .font(.title2.bold())
                .monospacedDigit()
            Text("left")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            progressBar(fraction: p.fraction)
        }
        .padding(12)
    }

    private func medium(_ p: SnapshotPayload) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(p.monthLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(formatted(p.totalLeft))
                    .font(.title.bold())
                    .monospacedDigit()
                Text("left of \(formatted(p.totalBudgeted))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                progressBar(fraction: p.fraction)
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(p.topEnvelopes.prefix(3), id: \.name) { env in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color(hexString: env.colorHex) ?? SharedTheme.primary)
                            .frame(width: 8, height: 8)
                        Text(env.name)
                            .font(.caption2)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text(formatted(env.left))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
    }

    private var placeholder: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Vault")
                .font(.headline)
            Text("Open Vault to set up budget")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
    }

    // MARK: - Helpers

    private func progressBar(fraction: Double) -> some View {
        let color: Color = {
            if fraction >= 1.0 { return SharedTheme.danger }
            if fraction >= 0.85 { return SharedTheme.warning }
            return SharedTheme.success
        }()
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(SharedTheme.surface)
                Capsule().fill(color).frame(width: geo.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 6)
    }

    private func formatted(_ amount: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = .current
        return f.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }
}

private extension Color {
    init?(hexString: String) {
        var s = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        let r = Double((v >> 16) & 0xFF) / 255.0
        let g = Double((v >>  8) & 0xFF) / 255.0
        let b = Double( v        & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}
