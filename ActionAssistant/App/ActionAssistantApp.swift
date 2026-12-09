import SwiftUI

@main
struct ActionAssistantApp: App {
    @State private var settingsStore = AppSettingsStore.loadFromDisk()
    @State private var healthSession = HealthSession()

    var body: some Scene {
        WindowGroup {
            ContentView(
                settingsStore: settingsStore,
                healthSession: healthSession
            )
        }
    }
}
