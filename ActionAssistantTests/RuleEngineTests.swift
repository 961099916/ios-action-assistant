import XCTest
@testable import ActionAssistant

final class RuleEngineTests: XCTestCase {
    private var rules: [RuleDefinition]!
    private var settings: AppSettings!

    override func setUpWithError() throws {
        try super.setUpWithError()
        if let bundled = Bundle.main.url(forResource: "builtin-rules", withExtension: "json") {
            rules = try JSONDecoder().decode([RuleDefinition].self, from: Data(contentsOf: bundled))
        } else {
            let path = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("ActionAssistant/Resources/builtin-rules.json")
            rules = try JSONDecoder().decode([RuleDefinition].self, from: Data(contentsOf: path))
        }
        settings = .default
    }

    func testShortNightTriggersWhenBelowThreshold() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.sleepMinutesLastNight = 360

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertTrue(hits.contains(where: { $0.ruleId == "sleep.short_night" }))
    }

    func testShortNightDoesNotTriggerWhenAboveThreshold() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.sleepMinutesLastNight = 420

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertFalse(hits.contains(where: { $0.ruleId == "sleep.short_night" }))
    }

    func testShortNightDoesNotTriggerWhenSleepMissing() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.sleepMinutesLastNight = nil

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertFalse(hits.contains(where: { $0.ruleId == "sleep.short_night" }))
    }

    func testHighRHRTriggersAndMissingHRVPathSafe() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.restingHeartRate = 72
        context.hrvSDNN = nil

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertTrue(hits.contains(where: { $0.ruleId == "recovery.high_rhr" }))
    }

    func testHighRHRDoesNotTriggerWhenBelowThreshold() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.restingHeartRate = 55

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertFalse(hits.contains(where: { $0.ruleId == "recovery.high_rhr" }))
    }

    func testDisabledRuleDoesNotHit() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.sleepMinutesLastNight = 300
        settings.ruleEnabledOverrides["sleep.short_night"] = false

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertFalse(hits.contains(where: { $0.ruleId == "sleep.short_night" }))
    }

    func testGlobalOffSkipsAllRules() {
        var context = HealthContext.empty
        context.asOf = Date()
        context.sleepMinutesLastNight = 300
        context.restingHeartRate = 80
        settings.isGloballyEnabled = false

        let hits = RuleEngine.evaluate(rules: rules, context: context, settings: settings)
        XCTAssertTrue(hits.isEmpty)
    }

    func testMinimalOperatorsAndOrNotEq() {
        let node: ConditionNode = .and([
            .or([
                .comparison(op: "eq", left: .number(1), right: .number(1)),
                .comparison(op: "eq", left: .number(0), right: .number(1)),
            ]),
            .not(.comparison(op: "eq", left: .number(1), right: .number(2))),
            .comparison(op: "neq", left: .null, right: .number(1)),
        ])
        XCTAssertTrue(ConditionEvaluator.evaluate(node, context: .empty, settings: .default))
    }

    func testBuiltinJSONDecodes() throws {
        XCTAssertEqual(rules.count, 2)
        XCTAssertEqual(Set(rules.map(\.id)), Set(["sleep.short_night", "recovery.high_rhr"]))
    }
}
