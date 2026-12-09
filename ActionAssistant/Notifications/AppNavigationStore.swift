import Foundation
import Observation

@Observable
@MainActor
final class AppNavigationStore {
    var pendingHitId: UUID?
    var lastOpenedHit: PersistedRuleHit?
    var bannerMessage: String?

    func openHit(id: UUID, store: RuleHitStore) {
        pendingHitId = id
        lastOpenedHit = store.hit(id: id)
        if let hit = lastOpenedHit {
            bannerMessage = "已打开命中：\(hit.title)（\(id.uuidString.prefix(8))…）"
        } else {
            bannerMessage = "已解析深链 hit id，但本地尚无该命中记录：\(id.uuidString)"
        }
    }

    func clearBanner() {
        bannerMessage = nil
    }
}
