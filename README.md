# 九夏（iOS Action Assistant）

独立 iOS App「九夏」：读授权的 HealthKit 数据 → 本地规则判定 → 本地通知 → 半自动执行（App 内确认页或 Shortcuts）。P0 = HealthKit + 规则 + 通知/Shortcuts；无信用卡模块；无 openGym 编译期强依赖。

**半自动须用户点通知或确认页；禁止承诺后台静默操控其它 App。**

## Open in Xcode

```bash
open ActionAssistant.xcodeproj
```

- Display name: 九夏 · Bundle ID: `com.jiuxialb.AiAssistant`（已裁定，见 `docs/decisions.md` Q1）
- Scheme / Target: `ActionAssistant`
- Minimum iOS: 17+（临时默认，见 Q2）
- Capabilities scaffolded: HealthKit (+ background delivery), time-sensitive notifications placeholder
- Signing: Automatic; set your Development Team in Xcode before device install（Q7：开发期真机调试即可）
- 真机注意：HealthKit 数据与通知行为以真机为准；Personal Team 约 7 天重签可接受

Simulator build / tests:

```bash
xcodebuild -scheme ActionAssistant -destination 'platform=iOS Simulator,name=iPhone 16' build test
```

## Docs & decisions

| File | Purpose |
| :--- | :--- |
| `docs/decisions.md` | Q1–Q13；Q1/Q7 已裁定，其余多为临时默认 |
| `docs/product-spec-pointer.md` | Absolute vault paths to SSOT wiki files |
| `AGENTS.md` | AI entry: read order, hard limits, Trellis pointer |
| `.trellis/` | Trellis workflow / specs / tasks |

主规格章节与任务卡附录在 Obsidian vault（路径见 `docs/product-spec-pointer.md`）。下一张任务卡：**T4 · RuleEngine + 内置规则 JSON**。

## Layout

```text
ActionAssistant/          # SwiftUI sources
  App/ Health/ Rules/ Notifications/ Confirm/ Shortcuts/ Settings/ Storage/
ActionAssistantTests/
ActionAssistant.xcodeproj
docs/
.trellis/
```

Regenerate the Xcode project after editing `project.yml`:

```bash
xcodegen generate
```
