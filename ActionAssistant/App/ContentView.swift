import SwiftUI

struct ContentView: View {
    @Bindable var settingsStore: AppSettingsStore
    @Bindable var healthSession: HealthSession
    var hitStore: RuleHitStore
    @Bindable var navigationStore: AppNavigationStore

    var body: some View {
        TabView {
            NavigationStack {
                TodayView(
                    isGloballyEnabled: settingsStore.settings.isGloballyEnabled,
                    settings: settingsStore.settings,
                    healthSession: healthSession
                )
            }
            .tabItem {
                Label("今日", systemImage: "sun.max")
            }

            NavigationStack {
                RulesView(settingsStore: settingsStore)
            }
            .tabItem {
                Label("规则", systemImage: "list.bullet.rectangle")
            }

            NavigationStack {
                SettingsView(
                    store: settingsStore,
                    healthSession: healthSession,
                    hitStore: hitStore,
                    navigationStore: navigationStore
                )
            }
            .tabItem {
                Label("设置", systemImage: "gearshape")
            }
        }
        .sheet(isPresented: Binding(
            get: { navigationStore.isConfirmPresented },
            set: { presented in
                navigationStore.isConfirmPresented = presented
                if !presented {
                    navigationStore.pendingHitId = nil
                }
            }
        )) {
            if let id = navigationStore.pendingHitId {
                ConfirmView(
                    hitID: id,
                    hitStore: hitStore,
                    defaultShortcutName: settingsStore.settings.defaultShortcutName
                ) { resolution in
                    navigationStore.lastOpenedHit = hitStore.hit(id: id)
                    navigationStore.bannerMessage = "命中已更新为：\(resolution.displayName)"
                }
            }
        }
        .safeAreaInset(edge: .top) {
            if let message = navigationStore.bannerMessage {
                VStack(alignment: .leading, spacing: 6) {
                    Text("确认结果")
                        .font(.caption.weight(.semibold))
                    Text(message)
                        .font(.footnote)
                    Button("关闭") {
                        navigationStore.clearBanner()
                    }
                    .font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.ultraThinMaterial)
            }
        }
    }
}

#Preview {
    ContentView(
        settingsStore: AppSettingsStore(),
        healthSession: HealthSession(),
        hitStore: RuleHitStore(),
        navigationStore: AppNavigationStore()
    )
}
