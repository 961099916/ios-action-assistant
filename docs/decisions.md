# Decisions — iOS Action Assistant（九夏）

## How to use
- Status: 临时默认（规格建议值） | 已裁定 | 废弃
- Change a row → bump "Updated"; do not delete history (add a dated note under the row).

Updated: 2026-12-09 (Q1/Q7 settled; T5–T10 MVP §11.1 acceptance recorded; SideStore CI IPA documented)

## Open / provisional (from vault §13)

| ID | Topic | Status | Current value | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Q1 | App display name / Bundle ID | 已裁定 | 显示名「九夏」；Bundle ID `com.jiuxialb.AiAssistant`；Target/Scheme 仍为 `ActionAssistant` | 见下方 Settled |
| Q2 | Minimum iOS | 临时默认（规格建议值） | iOS 17+ | AlarmKit → P1 |
| Q3 | Storage | 临时默认（规格建议值） | JSON + Codable（规则少）；命中日志同目录 | |
| Q4 | Sleep/recovery thresholds | 临时默认（规格建议值） | 见主规格 §7.4 | Settings 可改 |
| Q5 | Write HealthKit in MVP | 临时默认（规格建议值） | 否（只读） | |
| Q6 | Ship Shortcuts template | 临时默认（规格建议值） | 安装说明 + 动作列表；不依赖私有 API 装指令 | |
| Q7 | Distribution | 已裁定 | 开发期真机调试即可（不定付费账号 / TestFlight 为长期路径） | 见下方 Settled；主人自行设置 Development Team |
| Q8 | P1 openGym auth/resources | 临时默认（规格建议值） | 只读今日计划+最近训练；鉴权随实例 | P0 不实现 |
| Q9 | Confirm-page action whitelist | 临时默认（规格建议值） | 标记已确认 + 可选跑 Shortcuts | 无地图/支付 |
| Q10 | Localization | 临时默认（规格建议值） | P0 仅中文 | |
| Q11 | Notification badge / critical | 临时默认（规格建议值） | alert+sound；badge 关；无 critical | |
| Q12 | Third-party recovery score | 临时默认（规格建议值） | 只用 HK 原始指标代理 | |
| Q13 | Sync desktop health_daily.csv | 临时默认（规格建议值） | 不同步；App 直连 HealthKit | |

## Settled (append below)

### 2026-12-09 — Q1 App display name / Bundle ID
- Status: 已裁定
- Value: 显示名「九夏」；Bundle ID `com.jiuxialb.AiAssistant`
- Prior provisional: 显示名「行动助手」；Bundle ID `com.jiahao.ActionAssistant`
- Notes: Xcode target/scheme name remains `ActionAssistant` for less churn.

### 2026-12-09 — Q7 Distribution
- Status: 已裁定
- Value: 开发期真机调试即可；不定付费 Apple Developer / TestFlight 作为长期路径
- Prior provisional: 开发期真机；长期建议付费开发者账号
- Notes: Owner sets Development Team in Xcode; Personal Team ≈7-day resign is acceptable for now. No TestFlight/CI distribution scaffolding in P0.

### 2026-12-09 — SideStore unsigned IPA CI (post-P0 convenience)
- Status: 工程约定（不改变 Q7：不定付费账号为长期路径）
- Value: GitHub Actions builds an unsigned `Jiuxia-unsigned.ipa` (`CODE_SIGNING_ALLOWED=NO`); artifact `jiuxia-sidestore-ipa`; no paid Apple membership and no signing secrets in CI. SideStore/AltStore re-signs with free Apple ID; ~7-day refresh documented in `docs/sidestore.md`.
- Notes: Optional paid Program remains out of scope; free-path limits (3 apps, 7-day expiry, entitlement quirks) are documented, not worked around with invented secrets.

### 2026-12-09 — SideStore Release URL (`sidestore-ipa-latest`)
- Status: 工程约定
- Value: Successful main / `workflow_dispatch` builds create-or-update GitHub Release tag `sidestore-ipa-latest` with asset `Jiuxia-unsigned.ipa` (`contents: write` via `GITHUB_TOKEN` only). Stable URL: `https://github.com/961099916/ios-action-assistant/releases/download/sidestore-ipa-latest/Jiuxia-unsigned.ipa`. PRs still build the artifact but do not publish the Release.


### 2026-12-09 — Notification deep link scheme (T5)
- Status: 已裁定（工程约定）
- Value: `actionassistant://hit/{ruleHitId}`
- Notes: Display name is 九夏; URL scheme kept as `actionassistant` for stability (not tied to Bundle ID). Notification category actions are stubs and must not run Shortcuts. ConfirmView (T6) opens from this deep link.

### 2026-12-09 — ConfirmView resolution (T6 / Q9 provisional)
- Status: 临时默认（规格建议值）仍适用
- Value: Confirm buttons write `userResolution` = confirmed / snoozed / dismissed / shortcutLaunched; 「执行建议」可前台拉起 Shortcuts（T7）；maps/payment `openURL` actions are filtered out of Confirm UI.

### 2026-12-09 — ShortcutsBridge (T7 / Q6 provisional)
- Status: 临时默认（规格建议值）仍适用
- Value: Foreground-only `shortcuts://run-shortcut` (+ optional x-callback); Settings `defaultShortcutName`; user must create the shortcut themselves — no private API install; never invoke from notification extension / background.

### 2026-12-09 — ActionPlanner path / cooldown / quiet (T8 / US-04)
- Status: 临时默认（规格建议值）仍适用
- Value: Notification payload stamps `executionPath` from Settings; tap routes Confirm vs foreground Shortcuts. Cooldown by `ruleId` + `cooldownHours`; quiet window skips when `quietHoursRespect`. Skip reasons visible in Settings debug.

### 2026-12-09 — Today summary / empty states (T9 / US-02)
- Status: 临时默认（规格建议值）仍适用
- Value: Today shows sleep/RHR/HRV with honest「无数据」notes; rule-basis hints use Settings thresholds; no credit-card/openGym P0 copy; simulator fixture preview labeled non-HealthKit.

### 2026-12-09 — P0 MVP acceptance record (T10 / §11.1)
- Status: 工程侧通过；真机点击项待主人确认
- Value: See `docs/mvp-acceptance.md`. T11 OpenGym is P1 and does not block T10.

