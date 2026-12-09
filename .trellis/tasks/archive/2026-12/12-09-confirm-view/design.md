# T6 Design

## Components
- `UserResolution` — pending | confirmed | snoozed | dismissed
- `ConfirmView` — hit detail + confirmable actions + 执行建议 / 稍后提醒 / 忽略
- `RuleHitStore` — upsert keeps resolution; `applyResolution` idempotent; `confirmableActions` filter
- `AppNavigationStore.isConfirmPresented` — sheet driven from deep link / test notification

## Flow
Notification/deep link → `openHit` → Confirm sheet → resolve → persist `userResolution` (+ optional cancel notification)

## Out of scope (T7+)
- ShortcutsBridge / runShortcut launch
- Full snooze re-schedule (T8)
