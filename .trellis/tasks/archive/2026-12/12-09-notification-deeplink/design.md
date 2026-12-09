# T5 Design

## Components
- `NotificationService` — UNUserNotificationCenter auth (alert+sound), categories CONFIRM/SNOOZE/DISMISS stubs, schedule RuleHit payload; **no Shortcuts**
- `DeepLink` — `actionassistant://hit/{uuid}` parse/build
- `RuleHitStore` — JSON persistence for hit lookup
- `AppNavigationStore` — pending hit + banner until ConfirmView (T6)

## Flow
Test/settings → upsert RuleHit → schedule local notification → tap → delegate/onOpenURL → openHit(id)
