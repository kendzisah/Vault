import SwiftUI
import StoreKit

// §12.1 — pre-purchase gate. Trust → pricing reveal → CTA.
struct PaywallView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(PurchaseManager.self) private var purchase

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                hero
                    .padding(.top, Theme.Spacing.xxl)

                VStack(spacing: Theme.Spacing.xs) {
                    Text("Vault")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)

                    tagline
                }

                trustPillars
                    .padding(.horizontal, Theme.Spacing.lg)

                pricingCard
                    .padding(.horizontal, Theme.Spacing.lg)

                primaryCTA
                    .padding(.horizontal, Theme.Spacing.lg)

                Button("Restore Purchase") {
                    Task { await purchase.restore(into: settings) }
                }
                .font(.subheadline)
                .foregroundStyle(Theme.primary)
                .accessibilityHint("Restores a previous purchase made with this Apple ID.")

                Text("No subscription. No account. No data shared.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.bottom, Theme.Spacing.xl)
            }
        }
        .background(Theme.background)
        .task {
            if purchase.product == nil {
                await purchase.loadProduct()
            }
        }
    }

    // MARK: - Sections

    private var hero: some View {
        ZStack {
            ForEach(0..<3) { idx in
                Circle()
                    .stroke(Theme.primary.opacity(0.12), style: .init(lineWidth: 1, dash: [4, 4]))
                    .frame(width: 160 + CGFloat(idx) * 36)
            }
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(
                    colors: [Theme.primary, Theme.primary.opacity(0.78)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .frame(width: 120, height: 120)
                .overlay {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 56, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .shadow(color: Theme.primary.opacity(0.35), radius: 24, y: 12)
        }
        .accessibilityHidden(true)
    }

    private var tagline: some View {
        (Text("Your budget. Your device. ")
            .foregroundStyle(Theme.textSecondary)
         + Text("Nobody else's.")
            .foregroundStyle(Theme.textPrimary))
        .font(.title3)
        .multilineTextAlignment(.center)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    private var trustPillars: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            pillar(symbol: "lock.fill",
                   title: "No bank credentials ever",
                   subtitle: "Type it in, own it forever.")
            pillar(symbol: "wifi.slash",
                   title: "Works completely offline",
                   subtitle: "Zero network calls. Verified.")
            pillar(symbol: "checkmark.shield.fill",
                   title: "Pay once. Use forever.",
                   subtitle: "No subscription. No lock-in.")
        }
        .padding(Theme.Spacing.md)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
    }

    private func pillar(symbol: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var pricingCard: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text("Others charge $14.99/mo")
                .font(.subheadline)
                .strikethrough()
                .foregroundStyle(Theme.textSecondary)

            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                Text(displayPrice)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .monospacedDigit()
                Text("· one time")
                    .font(.headline)
                    .foregroundStyle(Theme.textSecondary)
            }

            Text("Includes all future updates")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(Theme.Spacing.md)
        .background(Theme.primaryLight, in: RoundedRectangle(cornerRadius: Theme.Shape.cardRadius))
    }

    private var displayPrice: String {
        purchase.product?.displayPrice ?? "$5.99"
    }

    @ViewBuilder
    private var primaryCTA: some View {
        VStack(spacing: Theme.Spacing.sm) {
            if case let .error(message) = purchase.phase {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.sm)
                    .padding(.horizontal, Theme.Spacing.md)
                    .background(Theme.danger.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
                    .accessibilityAddTraits(.isStaticText)
            }

            Button {
                Task { await purchase.purchase(into: settings) }
            } label: {
                ZStack {
                    if purchase.phase == .purchasing {
                        HStack(spacing: Theme.Spacing.sm) {
                            ProgressView().controlSize(.small).tint(.white)
                            Text("Processing…")
                        }
                    } else {
                        Text("Unlock Vault")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Theme.primary, in: RoundedRectangle(cornerRadius: Theme.Shape.buttonRadius))
            }
            .disabled(purchase.phase == .purchasing)
            .accessibilityLabel("Unlock Vault for \(displayPrice), one-time purchase")
        }
    }
}

#Preview {
    PaywallView()
        .environment(AppSettings())
        .environment(PurchaseManager())
}
