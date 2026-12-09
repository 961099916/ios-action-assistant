import Foundation

enum DeepLink: Equatable, Sendable {
    case ruleHit(UUID)

    /// Scheme kept as `actionassistant` for stability (display name is 九夏).
    static let scheme = "actionassistant"
    static let hitHost = "hit"

    /// Optional x-callback return into the app after a Shortcuts run (T7).
    static let callbackAfterShortcut = "\(scheme)://shortcut-done"

    static func url(forHitId id: UUID) -> URL {
        URL(string: "\(scheme)://\(hitHost)/\(id.uuidString)")!
    }

    static func parse(_ url: URL) -> DeepLink? {
        guard let scheme = url.scheme?.lowercased(), scheme == Self.scheme else {
            return nil
        }

        let host = (url.host ?? "").lowercased()
        let pathParts = url.path.split(separator: "/").map(String.init)

        if host == hitHost, let first = pathParts.first, let id = UUID(uuidString: first) {
            return .ruleHit(id)
        }

        // Fallback: actionassistant:///hit/{id}
        if host.isEmpty, pathParts.count >= 2, pathParts[0].lowercased() == hitHost,
           let id = UUID(uuidString: pathParts[1]) {
            return .ruleHit(id)
        }

        return nil
    }
}
