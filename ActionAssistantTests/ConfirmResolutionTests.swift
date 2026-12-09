import XCTest
@testable import ActionAssistant

@MainActor
final class ConfirmResolutionTests: XCTestCase {
    func testApplyResolutionPersistsAndIsIdempotent() {
        let store = RuleHitStore()
        let hit = RuleHit(
            ruleId: "sleep.short_night",
            title: "睡眠偏短",
            reasonSummary: "昨晚约 360 分钟",
            contextSnapshot: .empty,
            suggestedActions: [
                ActionSpec(kind: "confirmInApp", confirmTitle: "调整今晚", confirmDetail: "休息"),
            ]
        )
        store.upsert(hit)

        let first = store.applyResolution(id: hit.id, resolution: .confirmed)
        XCTAssertEqual(first?.resolution, .confirmed)
        XCTAssertNotNil(first?.resolvedAt)

        let second = store.applyResolution(id: hit.id, resolution: .confirmed)
        XCTAssertEqual(second?.resolution, .confirmed)
        XCTAssertEqual(store.hit(id: hit.id)?.resolution, .confirmed)
    }

    func testUpsertDoesNotResetExistingResolution() {
        let store = RuleHitStore()
        let hit = RuleHit(
            ruleId: "recovery.high_rhr",
            title: "静息心率偏高",
            reasonSummary: "72 bpm",
            contextSnapshot: .empty,
            suggestedActions: []
        )
        store.upsert(hit)
        _ = store.applyResolution(id: hit.id, resolution: .dismissed)

        // Re-open / re-schedule same id should keep dismissal.
        store.upsert(hit)
        XCTAssertEqual(store.hit(id: hit.id)?.resolution, .dismissed)
    }

    func testConfirmableActionsExcludeMapsAndPay() {
        let hit = PersistedRuleHit(from: RuleHit(
            ruleId: "x",
            title: "t",
            reasonSummary: "r",
            contextSnapshot: .empty,
            suggestedActions: [
                ActionSpec(kind: "confirmInApp", confirmTitle: "OK"),
                ActionSpec(kind: "openURL", url: "https://maps.apple.com/?q=gym"),
                ActionSpec(kind: "openURL", url: "weixin://wap/pay"),
                ActionSpec(kind: "runShortcut", shortcutName: "恢复夜"),
            ]
        ))
        let kinds = Set(hit.confirmableActions.map(\.kind))
        XCTAssertTrue(kinds.contains("confirmInApp"))
        XCTAssertTrue(kinds.contains("runShortcut"))
        XCTAssertFalse(kinds.contains("openURL"))
    }
}
