import Foundation

/// Semi-automatic execution path after a notification tap (placeholder until T5–T8).
enum SemiAutoPath: String, Codable, CaseIterable, Identifiable {
    case confirmPage
    case shortcuts

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .confirmPage: return "确认页"
        case .shortcuts: return "Shortcuts"
        }
    }
}

/// Quiet-hours window stored as minutes from midnight (0...1439).
struct QuietHours: Codable, Equatable {
    var enabled: Bool
    /// Inclusive start, minutes from midnight.
    var startMinutes: Int
    /// Exclusive end, minutes from midnight (may wrap past midnight).
    var endMinutes: Int

    static let `default` = QuietHours(enabled: false, startMinutes: 22 * 60, endMinutes: 7 * 60)

    var startDateComponents: DateComponents {
        DateComponents(hour: startMinutes / 60, minute: startMinutes % 60)
    }

    var endDateComponents: DateComponents {
        DateComponents(hour: endMinutes / 60, minute: endMinutes % 60)
    }
}

struct AppSettings: Codable, Equatable {
    /// Global enable / pause for rules evaluation & notifications (later cards).
    var isGloballyEnabled: Bool
    var semiAutoPath: SemiAutoPath
    var defaultShortcutName: String
    var quietHours: QuietHours
    /// Target sleep duration in minutes (Settings UI; Q4 临时默认).
    var targetSleepMinutes: Int
    /// Short-night rule threshold (spec §7.4 default 390).
    var shortSleepThresholdMinutes: Int
    /// Simple RHR alert threshold until 7-day baseline lands (Q4 临时默认).
    var rhrAlertThresholdBPM: Double
    /// Per-rule enable overrides keyed by rule id.
    var ruleEnabledOverrides: [String: Bool]

    static let `default` = AppSettings(
        isGloballyEnabled: true,
        semiAutoPath: .confirmPage,
        defaultShortcutName: "",
        quietHours: .default,
        targetSleepMinutes: 7 * 60,
        shortSleepThresholdMinutes: 390,
        rhrAlertThresholdBPM: 60,
        ruleEnabledOverrides: [:]
    )

    init(
        isGloballyEnabled: Bool,
        semiAutoPath: SemiAutoPath,
        defaultShortcutName: String,
        quietHours: QuietHours,
        targetSleepMinutes: Int,
        shortSleepThresholdMinutes: Int,
        rhrAlertThresholdBPM: Double,
        ruleEnabledOverrides: [String: Bool]
    ) {
        self.isGloballyEnabled = isGloballyEnabled
        self.semiAutoPath = semiAutoPath
        self.defaultShortcutName = defaultShortcutName
        self.quietHours = quietHours
        self.targetSleepMinutes = targetSleepMinutes
        self.shortSleepThresholdMinutes = shortSleepThresholdMinutes
        self.rhrAlertThresholdBPM = rhrAlertThresholdBPM
        self.ruleEnabledOverrides = ruleEnabledOverrides
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isGloballyEnabled = try container.decodeIfPresent(Bool.self, forKey: .isGloballyEnabled) ?? true
        semiAutoPath = try container.decodeIfPresent(SemiAutoPath.self, forKey: .semiAutoPath) ?? .confirmPage
        defaultShortcutName = try container.decodeIfPresent(String.self, forKey: .defaultShortcutName) ?? ""
        quietHours = try container.decodeIfPresent(QuietHours.self, forKey: .quietHours) ?? .default
        targetSleepMinutes = try container.decodeIfPresent(Int.self, forKey: .targetSleepMinutes) ?? 7 * 60
        shortSleepThresholdMinutes = try container.decodeIfPresent(Int.self, forKey: .shortSleepThresholdMinutes) ?? 390
        rhrAlertThresholdBPM = try container.decodeIfPresent(Double.self, forKey: .rhrAlertThresholdBPM) ?? 60
        ruleEnabledOverrides = try container.decodeIfPresent([String: Bool].self, forKey: .ruleEnabledOverrides) ?? [:]
    }
}
