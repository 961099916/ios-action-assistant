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
    /// Target sleep duration in minutes (threshold placeholder; used by T4).
    var targetSleepMinutes: Int

    static let `default` = AppSettings(
        isGloballyEnabled: true,
        semiAutoPath: .confirmPage,
        defaultShortcutName: "",
        quietHours: .default,
        targetSleepMinutes: 7 * 60
    )
}
