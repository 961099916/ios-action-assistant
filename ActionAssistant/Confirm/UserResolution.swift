import Foundation

/// Vault §5.1 RuleHit.userResolution values used in P0 Confirm flow.
enum UserResolution: String, Codable, CaseIterable, Sendable {
    case pending
    case confirmed
    case snoozed
    case dismissed

    var displayName: String {
        switch self {
        case .pending: return "待处理"
        case .confirmed: return "已确认"
        case .snoozed: return "稍后"
        case .dismissed: return "已忽略"
        }
    }
}
