import SwiftUI

struct ContentView: View {
    @Bindable var settingsStore: AppSettingsStore
    @Bindable var healthSession: HealthSession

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
                SettingsView(store: settingsStore, healthSession: healthSession)
            }
            .tabItem {
                Label("设置", systemImage: "gearshape")
            }
        }
    }
}

#Preview {
    ContentView(
        settingsStore: AppSettingsStore(),
        healthSession: HealthSession()
    )
}
