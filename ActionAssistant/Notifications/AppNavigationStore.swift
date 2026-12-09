import Foundation
import Observation

@Observable
@MainActor
final class AppNavigationStore {
    var pendingHitId: UUID?
    var lastOpenedHit: PersistedRuleHit?
    var bannerMessage: String?
    /// Drives ConfirmView sheet presentation.
    var isConfirmPresented: Bool = false

    func openHit(id: UUID, store: RuleHitStore) {
        pendingHitId = id
        lastOpenedHit = store.hit(id: id)
        isConfirmPresented = true
        if lastOpenedHit != nil {
            bannerMessage = nil
        } else {
            bannerMessage = "已解析深链 hit id，但本地尚无该命中记录：\(id.uuidString)"
        }
    }

    func dismissConfirm() {
        isConfirmPresented = false
    }

    func clearBanner() {
        bannerMessage = nil
    }
}
