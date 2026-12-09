# iOS 行动助手

独立 iOS App：读授权的 HealthKit 数据 → 本地规则判定 → 本地通知 → 半自动执行（App 内确认页或 Shortcuts）。P0 = HealthKit + 规则 + 通知/Shortcuts；无信用卡模块；无 openGym 编译期强依赖。

**半自动须用户点通知或确认页；禁止承诺后台静默操控其它 App。**

## Open in Xcode

```bash
open ActionAssistant.xcodeproj
```

- Scheme / Target: `ActionAssistant`
- Minimum iOS: 17+（临时默认，见 `docs/decisions.md` Q2）
- Capabilities scaffolded: HealthKit (+ background delivery), time-sensitive notifications placeholder
- Signing: Automatic; set your Development Team in Xcode before device install
- 真机注意：HealthKit 数据与通知行为以真机为准；Personal Team 约 7 天重签限制见 vault `ios-free-personal-team-install`

Simulator build check:

```bash
xcodebuild -scheme ActionAssistant -destination 'platform=iOS Simulator,name=iPhone 16' build
```

## Docs & decisions

| File | Purpose |
| :--- | :--- |
| `docs/decisions.md` | Q1–Q13 provisional defaults（规格建议值） |
| `docs/product-spec-pointer.md` | Absolute vault paths to SSOT wiki files |
| `AGENTS.md` | AI entry: read order, hard limits, Trellis pointer |
| `.trellis/` | Trellis workflow / specs / tasks |

主规格章节与任务卡附录在 Obsidian vault（路径见 `docs/product-spec-pointer.md`）。下一张任务卡：**T1 · App 壳 + Settings 壳**。

## Layout

```text
ActionAssistant/          # SwiftUI sources
  App/ Health/ Rules/ Notifications/ Confirm/ Shortcuts/ Settings/ Storage/
ActionAssistant.xcodeproj
docs/
.trellis/
```

Regenerate the Xcode project after editing `project.yml`:

```bash
xcodegen generate
```
