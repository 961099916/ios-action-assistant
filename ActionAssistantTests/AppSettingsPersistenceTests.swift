import XCTest
@testable import ActionAssistant

final class AppSettingsPersistenceTests: XCTestCase {
    func testSettingsCodableRoundTripKeepsPathQuietAndRuleToggles() throws {
        var settings = AppSettings.default
        settings.semiAutoPath = .shortcuts
        settings.defaultShortcutName = "恢复夜"
        settings.quietHours = QuietHours(enabled: true, startMinutes: 22 * 60, endMinutes: 7 * 60)
        settings.ruleEnabledOverrides = [
            "sleep.short_night": false,
            "recovery.high_rhr": true,
        ]
        settings.shortSleepThresholdMinutes = 360

        let data = try JSONEncoder().encode(settings)
        let loaded = try JSONDecoder().decode(AppSettings.self, from: data)

        XCTAssertEqual(loaded.semiAutoPath, .shortcuts)
        XCTAssertEqual(loaded.defaultShortcutName, "恢复夜")
        XCTAssertEqual(loaded.quietHours, settings.quietHours)
        XCTAssertEqual(loaded.ruleEnabledOverrides["sleep.short_night"], false)
        XCTAssertEqual(loaded.ruleEnabledOverrides["recovery.high_rhr"], true)
        XCTAssertEqual(loaded.shortSleepThresholdMinutes, 360)
    }

    func testStoreUpdatePersistsToApplicationSupport() throws {
        let filename = "app-settings-test-\(UUID().uuidString).json"
        var settings = AppSettings.default
        settings.semiAutoPath = .shortcuts
        settings.ruleEnabledOverrides["sleep.short_night"] = false

        try JSONFileStore.save(settings, to: filename)
        let loaded = try XCTUnwrap(JSONFileStore.load(AppSettings.self, from: filename))
        XCTAssertEqual(loaded.semiAutoPath, .shortcuts)
        XCTAssertEqual(loaded.ruleEnabledOverrides["sleep.short_night"], false)

        try? FileManager.default.removeItem(at: JSONFileStore.url(filename: filename))
    }
}
