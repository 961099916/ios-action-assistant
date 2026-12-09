import Foundation

/// Persists recent RuleHit snapshots for deep-link / Confirm (T6) lookup.
@MainActor
final class RuleHitStore {
    private static let filename = "rule-hits.json"
    private let maxCount = 200

    private(set) var hits: [PersistedRuleHit]

    init(hits: [PersistedRuleHit] = []) {
        self.hits = hits
    }

    static func loadFromDisk() -> RuleHitStore {
        do {
            if let loaded = try JSONFileStore.load([PersistedRuleHit].self, from: filename) {
                return RuleHitStore(hits: loaded)
            }
        } catch {
            return RuleHitStore()
        }
        return RuleHitStore()
    }

    func upsert(_ hit: RuleHit) {
        let persisted = PersistedRuleHit(from: hit)
        hits.removeAll { $0.id == persisted.id }
        hits.insert(persisted, at: 0)
        if hits.count > maxCount {
            hits = Array(hits.prefix(maxCount))
        }
        persist()
    }

    func hit(id: UUID) -> PersistedRuleHit? {
        hits.first { $0.id == id }
    }

    func persist() {
        try? JSONFileStore.save(hits, to: Self.filename)
    }
}

struct PersistedRuleHit: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var ruleId: String
    var title: String
    var firedAt: Date
    var reasonSummary: String
    var suggestedActions: [ActionSpec]
    var userResolution: String?

    init(from hit: RuleHit) {
        id = hit.id
        ruleId = hit.ruleId
        title = hit.title
        firedAt = hit.firedAt
        reasonSummary = hit.reasonSummary
        suggestedActions = hit.suggestedActions
        userResolution = "pending"
    }
}
