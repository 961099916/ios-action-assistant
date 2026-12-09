import SwiftUI

@main
struct ActionAssistantApp: App {
    @State private var settingsStore = AppSettingsStore.loadFromDisk()
    @State private var healthSession = HealthSession()
    @State private var hitStore = RuleHitStore.loadFromDisk()
    @State private var navigationStore = AppNavigationStore()

    init() {
        NotificationService.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(
                settingsStore: settingsStore,
                healthSession: healthSession,
                hitStore: hitStore,
                navigationStore: navigationStore
            )
            .onAppear {
                NotificationService.shared.onOpenHit = { [settingsStore, navigationStore, hitStore] id, stampedPath in
                    Task {
                        await handleOpen(
                            hitId: id,
                            stampedPath: stampedPath,
                            settingsStore: settingsStore,
                            hitStore: hitStore,
                            navigationStore: navigationStore
                        )
                    }
                }
            }
            .onOpenURL { url in
                guard case let .ruleHit(id)? = DeepLink.parse(url) else { return }
                Task {
                    await handleOpen(
                        hitId: id,
                        stampedPath: nil,
                        settingsStore: settingsStore,
                        hitStore: hitStore,
                        navigationStore: navigationStore
                    )
                }
            }
        }
    }

    /// US-04: payload path (if present) else current Settings path.
    @MainActor
    private func handleOpen(
        hitId: UUID,
        stampedPath: SemiAutoPath?,
        settingsStore: AppSettingsStore,
        hitStore: RuleHitStore,
        navigationStore: AppNavigationStore
    ) async {
        let path = stampedPath ?? settingsStore.settings.semiAutoPath
        switch path {
        case .confirmPage:
            navigationStore.openHit(id: hitId, store: hitStore)
        case .shortcuts:
            guard let hit = hitStore.hit(id: hitId) else {
                navigationStore.openHit(id: hitId, store: hitStore)
                navigationStore.bannerMessage = "路径为 Shortcuts，但本地无命中记录。"
                return
            }
            let name = ShortcutsBridge.resolvedShortcutName(
                actions: hit.confirmableActions,
                defaultName: settingsStore.settings.defaultShortcutName
            )
            guard let name else {
                navigationStore.openHit(id: hitId, store: hitStore)
                navigationStore.bannerMessage = "路径为 Shortcuts，但未配置指令名；已打开确认页。"
                return
            }
            do {
                try await ShortcutsBridge.run(name: name, input: hit.reasonSummary)
                _ = hitStore.applyResolution(id: hitId, resolution: .shortcutLaunched)
                navigationStore.lastOpenedHit = hitStore.hit(id: hitId)
                navigationStore.bannerMessage = "已按 Shortcuts 路径前台拉起「\(name)」。"
            } catch {
                navigationStore.openHit(id: hitId, store: hitStore)
                navigationStore.bannerMessage = "Shortcuts 拉起失败，已打开确认页：\(error.localizedDescription)"
            }
        }
    }
}
