import XCTest
@testable import ActionAssistant

final class TodaySummaryCopyTests: XCTestCase {
    func testMissingMetricsAreHonest() {
        XCTAssertEqual(TodaySummaryCopy.sleepValue(nil), "无数据")
        XCTAssertNotNil(TodaySummaryCopy.sleepNote(nil))
        XCTAssertEqual(TodaySummaryCopy.hrvValue(nil), "无数据")
        XCTAssertTrue(TodaySummaryCopy.hrvNote(nil)?.contains("不推断") == true)
        XCTAssertNil(TodaySummaryCopy.hrvNote(40))
    }

    func testRuleBasisDoesNotInventWhenMissing() {
        var context = HealthContext.empty
        context.asOf = Date()
        let lines = TodaySummaryCopy.ruleBasisHints(context: context, settings: .default)
        XCTAssertTrue(lines.contains(where: { $0.contains("无睡眠数据") }))
        XCTAssertTrue(lines.contains(where: { $0.contains("无静息心率") }))
        XCTAssertTrue(lines.contains(where: { $0.contains("无 HRV") }))
        XCTAssertFalse(lines.joined().localizedCaseInsensitiveContains("openGym"))
        XCTAssertFalse(lines.joined().localizedCaseInsensitiveContains("信用"))
        XCTAssertFalse(lines.joined().localizedCaseInsensitiveContains("credit"))
    }

    func testRuleBasisUsesThresholdsWhenPresent() {
        var context = HealthContext.empty
        context.sleepMinutesLastNight = 360
        context.restingHeartRate = 72
        context.hrvSDNN = 40
        var settings = AppSettings.default
        settings.shortSleepThresholdMinutes = 390
        settings.rhrAlertThresholdBPM = 60

        let lines = TodaySummaryCopy.ruleBasisHints(context: context, settings: settings)
        XCTAssertTrue(lines.contains(where: { $0.contains("可能触发「睡眠偏短」") }))
        XCTAssertTrue(lines.contains(where: { $0.contains("可能触发「静息心率偏高」") }))
        XCTAssertFalse(lines.contains(where: { $0.contains("无 HRV") }))
    }

    func testEmptyAuthorizedReason() {
        let both = TodaySummaryCopy.emptyAuthorizedReason(hasSleep: false, hasRHR: false)
        XCTAssertTrue(both.contains("不会用虚构数字"))
        XCTAssertFalse(both.localizedCaseInsensitiveContains("openGym"))
    }
}
