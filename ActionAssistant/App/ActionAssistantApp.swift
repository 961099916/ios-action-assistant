import SwiftUI

@main
struct ActionAssistantApp: App {
    @State private var settingsStore = AppSettingsStore.loadFromDisk()

    var body: some Scene {
        WindowGroup {
            ContentView(settingsStore: settingsStore)
        }
    }
}
