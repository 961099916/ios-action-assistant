# T1 · App 壳 + Settings 壳

## Goal
SwiftUI Tab：今日 / 规则 / 设置；设置页有总开关、半自动路径枚举占位、静音时段占位；设置可 JSON 持久化。

## In scope
- `App/` 入口与三 Tab 导航（中文标签）
- `Settings/` UI + `AppSettings` + `AppSettingsStore`
- `Storage/JSONFileStore`（Q3 JSON + Codable 临时默认）
- `Rules/` 占位列表（无引擎）

## Out of scope
- HealthKit 授权与读数（T2）
- 规则引擎（T4）、通知（T5）、半自动执行（T6–T8）

## Inputs
- 主规格 §3.1、§8.4、§10#1；`docs/decisions.md` Q1/Q3/Q10

## Outputs
- `ActionAssistant/App/{ActionAssistantApp,ContentView,TodayView}.swift`
- `ActionAssistant/Settings/{AppSettings,AppSettingsStore,SettingsView}.swift`
- `ActionAssistant/Storage/JSONFileStore.swift`
- `ActionAssistant/Rules/RulesPlaceholderView.swift`

## Acceptance
- [x] 三 Tab 可切换（今日 / 规则 / 设置）
- [x] 设置改动能暂时持久化（Application Support `app-settings.json`）
- [x] 无 HealthKit 也能跑；`xcodebuild` 模拟器构建成功

## Non-negotiables
- 半自动路径仅为占位枚举；不实现执行
- 临时默认保持可配置；无静默控它 App
