import XCTest
@testable import ActionAssistant

final class ActionPlannerTests: XCTestCase {
    private var rules: [RuleDefinition]!
    private var settings: AppSettings!
    private var calendar: Calendar!

    override func setUpWithError() throws {
        try super.setUpWithError()
        let path = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("ActionAssistant/Resources/builtin-rules.json")
        rules = try JSONDecoder().decode([RuleDefinition].self, from: Data(contentsOf: path))
        settings = .default
        calendar = Calendar(identifier: .gregorian)
    }

    func testQuietHoursWrapsMidnight() {
        let quiet = QuietHours(enabled: true, startMinutes: 22 * 60, endMinutes: 7 * 60)
        XCTAssertTrue(quiet.contains(minutesFromMidnight: 23 * 60))
        XCTAssertTrue(quiet.contains(minutesFromMidnight: 6 * 60 + 30))
        XCTAssertFalse(quiet.contains(minutesFromMidnight: 12 * 60))
        XCTAssertFalse(QuietHours(enabled: false, startMinutes: 0, endMinutes: 0)
            .contains(minutesFromMidnight: 23 * 60))
    }

    func testQuietHoursSkipsRespectingRules() {
        var quietSettings = settings!
        quietSettings.quietHours = QuietHours(enabled: true, startMinutes: 0, endMinutes: 24 * 60)

        var context = HealthContext.empty
        context.sleepMinutesLastNight = 360

        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 3))!
        let result = ActionPlanner.plan(
            rules: rules,
            context: context,
            settings: quietSettings,
            recentHits: [],
            now: now,
            calendar: calendar
        )

        XCTAssertTrue(result.scheduled.isEmpty)
        XCTAssertTrue(result.skipped.contains(where: {
            $0.ruleId == "sleep.short_night" && $0.reason == .quietHours
        }))
    }

    func testQuietHoursIgnoredWhenRuleDoesNotRespect() {
        var rule = rules.first { $0.id == "sleep.short_night" }!
        rule.quietHoursRespect = false

        var quietSettings = settings!
        quietSettings.quietHours = QuietHours(enabled: true, startMinutes: 0, endMinutes: 24 * 60)

        var context = HealthContext.empty
        context.sleepMinutesLastNight = 360
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 3))!

        let result = ActionPlanner.plan(
            rules: [rule],
            context: context,
            settings: quietSettings,
            recentHits: [],
            now: now,
            calendar: calendar
        )
        XCTAssertTrue(result.scheduled.contains(where: { $0.ruleId == "sleep.short_night" }))
    }

    func testCooldownBlocksSameRuleId() {
        var context = HealthContext.empty
        context.sleepMinutesLastNight = 360
        let now = Date()
        let recent = [
            PersistedRuleHit(from: RuleHit(
                ruleId: "sleep.short_night",
                title: "睡眠偏短",
                firedAt: now.addingTimeInterval(-3600),
                reasonSummary: "prior",
                contextSnapshot: .empty,
                suggestedActions: []
            )),
        ]

        let result = ActionPlanner.plan(
            rules: rules,
            context: context,
            settings: settings,
            recentHits: recent,
            now: now
        )
        XCTAssertFalse(result.scheduled.contains(where: { $0.ruleId == "sleep.short_night" }))
        XCTAssertTrue(result.skipped.contains(where: {
            $0.ruleId == "sleep.short_night" && $0.reason == .cooldown
        }))
    }

    func testPlanStampsCurrentExecutionPath() {
        var pathSettings = settings!
        pathSettings.semiAutoPath = .shortcuts
        var context = HealthContext.empty
        context.sleepMinutesLastNight = 360

        let result = ActionPlanner.plan(
            rules: rules,
            context: context,
            settings: pathSettings,
            recentHits: []
        )
        XCTAssertEqual(result.executionPath, .shortcuts)
    }

    func testIsInCooldownUsesHours() {
        var rule = rules.first { $0.id == "sleep.short_night" }!
        rule.cooldownHours = 2
        let now = Date()
        XCTAssertTrue(
            ActionPlanner.isInCooldown(rule: rule, lastFiredAt: now.addingTimeInterval(-3600), now: now)
        )
        XCTAssertFalse(
            ActionPlanner.isInCooldown(rule: rule, lastFiredAt: now.addingTimeInterval(-3 * 3600), now: now)
        )
    }
}
