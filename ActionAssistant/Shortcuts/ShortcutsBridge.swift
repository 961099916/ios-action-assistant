import Foundation
import UIKit

/// Foreground-only launcher for user-authored Shortcuts via `shortcuts://run-shortcut`.
/// Hard limit: never call from notification extensions or silent background work.
@MainActor
enum ShortcutsBridge {
    enum LaunchError: LocalizedError, Equatable {
        case emptyName
        case cannotBuildURL
        case cannotOpenURL(String)

        var errorDescription: String? {
            switch self {
            case .emptyName:
                return "未配置快捷指令名。请在设置里填写「默认快捷指令名」，并在「快捷指令」App 中自建同名指令。"
            case .cannotBuildURL:
                return "无法构造 shortcuts:// URL（名称编码失败）。"
            case .cannotOpenURL(let name):
                return "无法打开「快捷指令」App 或指令「\(name)」。请确认已安装「快捷指令」，且已自建同名指令（App 无法私有安装）。"
            }
        }
    }

    /// Builds `shortcuts://run-shortcut?name=…` (+ optional `input` / x-callback return).
    static func makeRunURL(
        name: String,
        input: String? = nil,
        xSuccess: String? = nil
    ) throws -> URL {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LaunchError.emptyName }

        var components = URLComponents()
        components.scheme = "shortcuts"
        if xSuccess != nil {
            components.host = "x-callback-url"
            components.path = "/run-shortcut"
        } else {
            components.host = "run-shortcut"
            components.path = ""
        }

        var items: [URLQueryItem] = [
            URLQueryItem(name: "name", value: trimmed),
        ]
        if let input, !input.isEmpty {
            items.append(URLQueryItem(name: "input", value: input))
        }
        if let xSuccess, !xSuccess.isEmpty {
            items.append(URLQueryItem(name: "x-success", value: xSuccess))
        }
        components.queryItems = items

        guard let url = components.url else { throw LaunchError.cannotBuildURL }
        return url
    }

    /// Opens Shortcuts in the foreground. Must only run while the app is active / user-driven.
    static func run(
        name: String,
        input: String? = nil,
        xSuccess: String? = DeepLink.callbackAfterShortcut
    ) async throws {
        let url = try makeRunURL(name: name, input: input, xSuccess: xSuccess)
        let opened = await UIApplication.shared.open(url, options: [:])
        if !opened {
            throw LaunchError.cannotOpenURL(name.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    /// Prefer action-level `shortcutName`, else Settings `defaultShortcutName`.
    static func resolvedShortcutName(
        actions: [ActionSpec],
        defaultName: String
    ) -> String? {
        if let named = actions
            .first(where: { $0.kind == "runShortcut" })?
            .shortcutName?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !named.isEmpty {
            return named
        }
        let fallback = defaultName.trimmingCharacters(in: .whitespacesAndNewlines)
        return fallback.isEmpty ? nil : fallback
    }
}
