# T7 Design

## Components
- `Shortcuts/ShortcutsBridge` — `makeRunURL` / `run` / `resolvedShortcutName`
- Settings — `defaultShortcutName` + 试跑按钮 + 自建说明
- ConfirmView — 「执行建议」若解析到名称则前台拉起，成功写 `shortcutLaunched`

## Hard limits
- No notification-extension / background silent openURL
- No private install of Shortcuts
- No maps/pay (unchanged from T6 Q9)
