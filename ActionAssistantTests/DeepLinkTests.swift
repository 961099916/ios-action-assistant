import XCTest
@testable import ActionAssistant

final class DeepLinkTests: XCTestCase {
    func testParseHitURL() {
        let id = UUID()
        let url = DeepLink.url(forHitId: id)
        XCTAssertEqual(DeepLink.parse(url), .ruleHit(id))
        XCTAssertEqual(url.scheme, "actionassistant")
    }

    func testParseRejectsOtherSchemes() {
        let url = URL(string: "https://example.com/hit/\(UUID().uuidString)")!
        XCTAssertNil(DeepLink.parse(url))
    }

    func testParsePathStyleFallback() {
        let id = UUID()
        let url = URL(string: "actionassistant:///hit/\(id.uuidString)")!
        XCTAssertEqual(DeepLink.parse(url), .ruleHit(id))
    }
}
