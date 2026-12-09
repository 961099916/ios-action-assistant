# Local notifications

- Local only in P0 (no remote push).
- Default presentation (Q11 临时默认): alert + sound; badge off; no critical alerts.
- Deep link scheme will be recorded in `docs/decisions.md` when T5 lands (e.g. `actionassistant://hit/{id}`).
- Notification extension must not run Shortcuts.
