import Foundation
#if canImport(AdServices)
import AdServices
#endif

// §5.2 + §7.2 — Apple-first-party attribution. NEVER hits the network.
// `captureASAToken()` saves the JWT-style token locally. `composeAttributionEmail()`
// returns a `mailto:` URL that the user must explicitly tap (Settings → Help us improve).
@MainActor
final class AttributionService {

    static let shared = AttributionService()

    static let supportEmail = "vault@flocktechnologies.com"

    func captureASAToken(into settings: AppSettings) async {
        guard settings.asaAttributionToken == nil else { return }
        #if canImport(AdServices)
        do {
            let token = try AAAttribution.attributionToken()
            settings.asaAttributionToken = token
        } catch {
            // ASA may not be available on this device or in this region; no-op.
        }
        #endif
    }

    func composeAttributionEmail(settings: AppSettings) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = Self.supportEmail

        let bodyLines: [String] = [
            "Survey answer: \(settings.attributionSource ?? "(not provided)")",
            "",
            "ASA token:",
            settings.asaAttributionToken ?? "(none — ASA unavailable or not yet captured)",
            "",
            "App version: \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?")",
            "Build: \(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?")"
        ]

        components.queryItems = [
            URLQueryItem(name: "subject", value: "Vault — how I found out"),
            URLQueryItem(name: "body", value: bodyLines.joined(separator: "\n"))
        ]

        return components.url
    }
}
