# 九夏（iOS Action Assistant）

独立 iOS App「九夏」：读授权的 HealthKit 数据 → 本地规则判定 → 本地通知 → 半自动执行（App 内确认页或 Shortcuts）。P0 = HealthKit + 规则 + 通知/Shortcuts；无信用卡模块；无 openGym 编译期强依赖。

**半自动须用户点通知或确认页；禁止承诺后台静默操控其它 App。**

## Shortcuts（须用户自建）

九夏通过前台 `shortcuts://run-shortcut?name=…` 拉起你在「快捷指令」App 里**事先创建的同名指令**。

1. 打开系统「快捷指令」，新建指令，名称与设置里「默认快捷指令名」一致（例如「恢复夜」）。
2. 在设置填写该名称；确认页「执行建议」或设置「试跑默认快捷指令」会前台跳转。
3. App **不会**、也无法用私有 API 替你安装指令；**禁止**后台静默调用。

设置可切换「确认页 / Shortcuts」；ActionPlanner 负责冷却与静音（同 `ruleId` 不重复吵）。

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

## SideStore IPA (CI, unsigned)

GitHub Actions workflow **iOS SideStore IPA** (`.github/workflows/ios-sidestore-ipa.yml`) builds an **unsigned** device IPA on push/PR to `main` and `workflow_dispatch`. No paid Apple Developer account and no signing secrets in the repo — SideStore re-signs on the phone with a free Apple ID.

- Artifact: `jiuxia-sidestore-ipa` → `Jiuxia-unsigned.ipa`
- Stable Release URL: https://github.com/961099916/ios-action-assistant/releases/download/sidestore-ipa-latest/Jiuxia-unsigned.ipa (GitHub access required while the repo is private)

- Install + ~7-day refresh / Shortcuts auto-renewal: **[`docs/sidestore.md`](docs/sidestore.md)**
- Local: `scripts/ios/package-unsigned-ipa.sh`


Simulator build / tests:

```bash
xcodebuild -scheme ActionAssistant -destination 'platform=iOS Simulator,name=iPhone 16' build test
```

## Docs & decisions

| File | Purpose |
| :--- | :--- |
| `docs/decisions.md` | Q1–Q13；Q1/Q7 已裁定，其余多为临时默认 |
| `docs/mvp-acceptance.md` | P0 §11.1 验收勾选与证据（T10） |
| `docs/sidestore.md` | CI 未签名 IPA → SideStore 安装与约 7 天续签 |
| `docs/product-spec-pointer.md` | Absolute vault paths to SSOT wiki files |
| `AGENTS.md` | AI entry: read order, hard limits, Trellis pointer |
| `.trellis/` | Trellis workflow / specs / tasks |

主规格章节与任务卡附录在 Obsidian vault（路径见 `docs/product-spec-pointer.md`）。P0 验收见 `docs/mvp-acceptance.md`。下一张任务卡：**T11 · OpenGymClient（P1，不阻塞 P0）**。

冷启动会从 JSON 恢复设置与规则开关；**不**声称杀掉 App 后后台仍 100% 触发通知。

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
