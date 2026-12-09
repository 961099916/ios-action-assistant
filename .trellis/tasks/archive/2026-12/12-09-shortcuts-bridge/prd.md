# T7 · ShortcutsBridge

## Goal
Foreground `shortcuts://run-shortcut` launcher; Settings configures default shortcut name; Confirm「执行」may optionally launch shortcut. User must create the shortcut themselves. No silent background Shortcuts.

## Acceptance
- [x] Foreground can attempt to open same-named shortcut (missing → understandable error)
- [x] README + Settings footer: user must create shortcut; no private API install
- [x] No background silent invocation (bridge is UIApplication.open only; notification path unchanged)
- [x] xcodebuild test succeeds
- [x] No full ActionPlanner cooldown/quiet (T8)
