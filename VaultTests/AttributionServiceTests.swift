import XCTest
@testable import Vault

@MainActor
final class AttributionServiceTests: XCTestCase {

    private var defaults: UserDefaults!
    private var settings: AppSettings!

    override func setUpWithError() throws {
        defaults = UserDefaults(suiteName: "vault.tests.\(UUID().uuidString)")!
        settings = AppSettings(defaults: defaults)
    }

    func test_composeEmail_isMailtoAndIncludesSurveyAndToken() {
        settings.attributionSource = "Reddit"
        settings.asaAttributionToken = "FAKE.TOKEN.VALUE"

        let url = AttributionService.shared.composeAttributionEmail(settings: settings)
        XCTAssertNotNil(url)

        let urlString = url!.absoluteString
        XCTAssertTrue(urlString.hasPrefix("mailto:"))

        let comps = URLComponents(url: url!, resolvingAgainstBaseURL: false)
        XCTAssertEqual(comps?.scheme, "mailto")

        let body = comps?.queryItems?.first(where: { $0.name == "body" })?.value ?? ""
        XCTAssertTrue(body.contains("Reddit"))
        XCTAssertTrue(body.contains("FAKE.TOKEN.VALUE"))
    }

    func test_composeEmail_isStillValidWithoutToken() {
        settings.attributionSource = "Friend or family"
        let url = AttributionService.shared.composeAttributionEmail(settings: settings)
        XCTAssertNotNil(url)
        let body = URLComponents(url: url!, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "body" })?.value ?? ""
        XCTAssertTrue(body.contains("Friend or family"))
        XCTAssertTrue(body.contains("none"))
    }
}
