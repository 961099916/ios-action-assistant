# Directory structure (iOS target)

Root: `ActionAssistant/` (Xcode target `ActionAssistant`).

| Folder | Responsibility |
| :--- | :--- |
| `App/` | `@main`, root views, scene wiring |
| `Health/` | HealthKit client, context builder |
| `Rules/` | Rule DSL engine + bundled JSON |
| `Notifications/` | Local notifications + deep links |
| `Confirm/` | ConfirmView / hit resolution UI |
| `Shortcuts/` | ShortcutsBridge / App Intents helpers |
| `Settings/` | Settings UI + `AppSettings` model |
| `Storage/` | Local persistence (JSON + Codable default) |

Do not add `OpenGym/` compile-time dependency in P0. Keep UI thin; put domain logic in named types, not View bodies.
