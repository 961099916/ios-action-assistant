# T6 · ConfirmView + userResolution

## Goal
Path A: notification/deep link → ConfirmView → 执行/稍后/忽略 with persisted `userResolution`; same-hit reopen is idempotent; no maps/pay; no ShortcutsBridge (T7).

## Acceptance
- [x] Deep link / pending hit opens ConfirmView sheet
- [x] Buttons write confirmed / snoozed / dismissed (persisted on RuleHitStore)
- [x] Upsert does not reset an existing resolution; re-apply same resolution is idempotent
- [x] Confirmable actions exclude maps/payment `openURL` (Q9)
- [x] No ShortcutsBridge / no map/pay actions executed
- [x] xcodebuild test SUCCEEDED (19 tests)
