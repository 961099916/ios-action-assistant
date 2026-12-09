import Foundation
import Observation

@Observable
@MainActor
final class AppSettingsStore {
    private static let filename = "app-settings.json"

    private(set) var settings: AppSettings
    private(set) var lastErrorMessage: String?

    init(settings: AppSettings = .default) {
        self.settings = settings
    }

    static func loadFromDisk() -> AppSettingsStore {
        do {
            if let loaded = try JSONFileStore.load(AppSettings.self, from: filename) {
                return AppSettingsStore(settings: loaded)
            }
        } catch {
            let store = AppSettingsStore()
            store.lastErrorMessage = "读取设置失败，已使用默认值：\(error.localizedDescription)"
            return store
        }
        return AppSettingsStore()
    }

    func update(_ mutate: (inout AppSettings) -> Void) {
        var next = settings
        mutate(&next)
        settings = next
        persist()
    }

    func persist() {
        do {
            try JSONFileStore.save(settings, to: Self.filename)
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "保存设置失败：\(error.localizedDescription)"
        }
    }
}
