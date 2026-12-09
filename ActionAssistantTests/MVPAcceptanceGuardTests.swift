import XCTest
@testable import ActionAssistant

/// Lightweight §11.1 guards runnable on simulator CI.
final class MVPAcceptanceGuardTests: XCTestCase {
    func testAtLeastTwoBuiltinRulesIncludingSleepAndRecovery() throws {
        let path = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("ActionAssistant/Resources/builtin-rules.json")
        let rules = try JSONDecoder().decode([RuleDefinition].self, from: Data(contentsOf: path))
        XCTAssertGreaterThanOrEqual(rules.count, 2)
        XCTAssertTrue(rules.contains(where: { $0.id == "sleep.short_night" }))
        XCTAssertTrue(rules.contains(where: { $0.id == "recovery.high_rhr" }))
        XCTAssertTrue(rules.allSatisfy { $0.cooldownHours > 0 })
        XCTAssertTrue(rules.contains(where: { $0.quietHoursRespect }))
    }

    func testNoOpenGymSourceTreeInP0() {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("ActionAssistant")
        let openGym = root.appendingPathComponent("OpenGym")
        XCTAssertFalse(
            FileManager.default.fileExists(atPath: openGym.path),
            "P0 must not ship OpenGym/ compile-time module"
        )
    }

    func testSemiAutoPathsCoverConfirmAndShortcuts() {
        XCTAssertEqual(Set(SemiAutoPath.allCases.map(\.rawValue)), ["confirmPage", "shortcuts"])
    }
}
