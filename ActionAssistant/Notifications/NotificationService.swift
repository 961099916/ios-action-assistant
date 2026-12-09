import Foundation
import UIKit
import UserNotifications

enum NotificationCategoryID {
    static let ruleHit = "RULE_HIT"
}

enum NotificationActionID {
    static let confirm = "ACTION_CONFIRM"
    static let snooze = "ACTION_SNOOZE"
    static let dismiss = "ACTION_DISMISS"
}

enum NotificationUserInfoKey {
    static let ruleHitId = "ruleHitId"
    static let ruleId = "ruleId"
    static let executionPath = "executionPath"
}

enum NotificationServiceError: LocalizedError, Equatable {
    case permissionDenied
    case schedulingFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "未获得通知权限。请在系统设置中允许九夏发送通知。"
        case .schedulingFailed(let message):
            return "调度通知失败：\(message)"
        }
    }
}

/// Local notifications only. Never runs Shortcuts from notification delivery/actions (hard limit).
@MainActor
final class NotificationService: NSObject {
    static let shared = NotificationService()

    private let center: UNUserNotificationCenter
    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    /// hitId + executionPath stamped on the notification (nil if missing).
    var onOpenHit: ((UUID, SemiAutoPath?) -> Void)?

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
        super.init()
    }

    func configure() {
        center.delegate = self
        registerCategories()
        Task { await refreshAuthorizationStatus() }
    }

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    /// Q11 临时默认: alert + sound; badge off; no critical.
    func requestAuthorization() async throws -> Bool {
        let granted = try await center.requestAuthorization(options: [.alert, .sound])
        await refreshAuthorizationStatus()
        return granted
    }

    func registerCategories() {
        let confirm = UNNotificationAction(
            identifier: NotificationActionID.confirm,
            title: "打开确认",
            options: [.foreground]
        )
        let snooze = UNNotificationAction(
            identifier: NotificationActionID.snooze,
            title: "稍后",
            options: []
        )
        let dismiss = UNNotificationAction(
            identifier: NotificationActionID.dismiss,
            title: "忽略",
            options: [.destructive]
        )
        let category = UNNotificationCategory(
            identifier: NotificationCategoryID.ruleHit,
            actions: [confirm, snooze, dismiss],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func scheduleRuleHitNotification(
        hit: RuleHit,
        executionPath: SemiAutoPath,
        delaySeconds: TimeInterval = 1
    ) async throws {
        await refreshAuthorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else {
            throw NotificationServiceError.permissionDenied
        }

        let content = UNMutableNotificationContent()
        content.title = hit.title
        content.body = hit.reasonSummary
        content.sound = .default
        content.badge = nil
        content.categoryIdentifier = NotificationCategoryID.ruleHit
        content.userInfo = [
            NotificationUserInfoKey.ruleHitId: hit.id.uuidString,
            NotificationUserInfoKey.ruleId: hit.ruleId,
            NotificationUserInfoKey.executionPath: executionPath.rawValue,
            "deepLink": DeepLink.url(forHitId: hit.id).absoluteString,
        ]
        // Explicit: never invoke Shortcuts from notification content or service extension.
        content.threadIdentifier = "rule-hit"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(delaySeconds, 0.5), repeats: false)
        let request = UNNotificationRequest(
            identifier: hit.id.uuidString,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
        } catch {
            throw NotificationServiceError.schedulingFailed(error.localizedDescription)
        }
    }

    func cancelNotification(hitId: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [hitId.uuidString])
        center.removeDeliveredNotifications(withIdentifiers: [hitId.uuidString])
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        // Never invoke Shortcuts from the notification extension / action delivery itself.
        let userInfo = response.notification.request.content.userInfo
        guard
            let raw = userInfo[NotificationUserInfoKey.ruleHitId] as? String,
            let id = UUID(uuidString: raw)
        else { return }

        switch response.actionIdentifier {
        case NotificationActionID.dismiss:
            return
        case NotificationActionID.snooze,
             NotificationActionID.confirm,
             UNNotificationDefaultActionIdentifier:
            break
        default:
            break
        }

        let pathRaw = userInfo[NotificationUserInfoKey.executionPath] as? String
        let path = pathRaw.flatMap(SemiAutoPath.init(rawValue:))

        await MainActor.run {
            onOpenHit?(id, path)
        }
    }
}
