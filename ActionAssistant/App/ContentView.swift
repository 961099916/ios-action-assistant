import SwiftUI

struct ContentView: View {
    @Bindable var settingsStore: AppSettingsStore

    var body: some View {
        TabView {
            NavigationStack {
                TodayView(isGloballyEnabled: settingsStore.settings.isGloballyEnabled)
            }
            .tabItem {
                Label("今日", systemImage: "sun.max")
            }

            NavigationStack {
                RulesPlaceholderView()
            }
            .tabItem {
                Label("规则", systemImage: "list.bullet.rectangle")
            }

            NavigationStack {
                SettingsView(store: settingsStore)
            }
            .tabItem {
                Label("设置", systemImage: "gearshape")
            }
        }
    }
}

#Preview {
    ContentView(settingsStore: AppSettingsStore())
}
