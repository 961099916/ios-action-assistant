# T5 · NotificationService + 深链

## Goal
Local notification scheduling; tap opens App with `ruleHitId` deep link `actionassistant://hit/{id}`.

## Acceptance
- [x] Settings can request notification permission and schedule a test notification
- [x] Deep link / notification tap parses hit id into AppNavigationStore (ConfirmView is T6)
- [x] Category action stubs do not run Shortcuts
- [x] Scheme recorded in docs/decisions.md
- [x] xcodebuild test SUCCEEDED (16 tests)
