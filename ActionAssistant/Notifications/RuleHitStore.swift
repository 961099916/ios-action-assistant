import Foundation

/// Persists recent RuleHit snapshots for deep-link / Confirm lookup.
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

    /// Insert or refresh hit metadata without clobbering an existing resolution.
    func upsert(_ hit: RuleHit) {
        if let index = hits.firstIndex(where: { $0.id == hit.id }) {
            var existing = hits[index]
            existing.title = hit.title
            existing.reasonSummary = hit.reasonSummary
            existing.suggestedActions = hit.suggestedActions
            existing.firedAt = hit.firedAt
            existing.ruleId = hit.ruleId
            hits[index] = existing
        } else {
            hits.insert(PersistedRuleHit(from: hit), at: 0)
        }
        if hits.count > maxCount {
            hits = Array(hits.prefix(maxCount))
        }
        persist()
    }

    func hit(id: UUID) -> PersistedRuleHit? {
        hits.first { $0.id == id }
    }

    func latestFired(ruleId: String) -> PersistedRuleHit? {
        ActionPlanner.latestFired(ruleId: ruleId, in: hits)
    }

    /// Idempotent: writing the same resolution again is a no-op success.
    @discardableResult
    func applyResolution(id: UUID, resolution: UserResolution, at date: Date = Date()) -> PersistedRuleHit? {
        guard let index = hits.firstIndex(where: { $0.id == id }) else { return nil }
        var item = hits[index]
        if item.resolution == resolution {
            return item
        }
        item.userResolution = resolution.rawValue
        item.resolvedAt = date
        hits[index] = item
        persist()
        return item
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
    var userResolution: String
    var resolvedAt: Date?

    var resolution: UserResolution {
        UserResolution(rawValue: userResolution) ?? .pending
    }

    /// Safe actions for Confirm UI (Q9): no map/payment.
    var confirmableActions: [ActionSpec] {
        suggestedActions.filter { action in
            switch action.kind {
            case "confirmInApp", "runShortcut", "none", "copyText":
                return true
            case "openURL":
                // Block maps/payment style URLs; allow nothing suspicious in P0.
                guard let url = action.url?.lowercased() else { return false }
                if url.contains("maps.apple.com") || url.contains("geo:") { return false }
                if url.contains("pay") || url.contains("alipay") || url.contains("weixin://wap/pay") { return false }
                return false // P0: do not surface openURL actions on Confirm
            default:
                return false
            }
        }
    }

    init(from hit: RuleHit) {
        id = hit.id
        ruleId = hit.ruleId
        title = hit.title
        firedAt = hit.firedAt
        reasonSummary = hit.reasonSummary
        suggestedActions = hit.suggestedActions
        userResolution = UserResolution.pending.rawValue
        resolvedAt = nil
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        ruleId = try container.decode(String.self, forKey: .ruleId)
        title = try container.decode(String.self, forKey: .title)
        firedAt = try container.decode(Date.self, forKey: .firedAt)
        reasonSummary = try container.decode(String.self, forKey: .reasonSummary)
        suggestedActions = try container.decodeIfPresent([ActionSpec].self, forKey: .suggestedActions) ?? []
        userResolution = try container.decodeIfPresent(String.self, forKey: .userResolution)
            ?? UserResolution.pending.rawValue
        resolvedAt = try container.decodeIfPresent(Date.self, forKey: .resolvedAt)
    }
}
