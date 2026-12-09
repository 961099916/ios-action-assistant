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
        .safeAreaInset(edge: .top) {
            if let message = navigationStore.bannerMessage {
                VStack(alignment: .leading, spacing: 6) {
                    Text("深链 / 通知")
                        .font(.caption.weight(.semibold))
                    Text(message)
                        .font(.footnote)
                    if let hit = navigationStore.lastOpenedHit {
                        Text("ruleId: \(hit.ruleId)")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                    }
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
