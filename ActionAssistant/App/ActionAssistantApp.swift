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
                NotificationService.shared.onOpenHit = { [navigationStore, hitStore] id in
                    navigationStore.openHit(id: id, store: hitStore)
                }
            }
            .onOpenURL { url in
                guard case let .ruleHit(id)? = DeepLink.parse(url) else { return }
                navigationStore.openHit(id: id, store: hitStore)
            }
        }
    }
}
