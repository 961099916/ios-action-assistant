# T2 · HealthKitClient + 授权 UI

## Goal
请求 HealthKit 读权限；能读昨夜睡眠与静息心率（有则显示）；今日页粗摘要；模拟器明确「无数据/须真机」且不崩溃。

## In scope
- `Health/HealthKitClient`（async，只读）
- `Health/HealthSession` 状态机 + 授权标记
- 今日 / 设置授权按钮与粗摘要展示
- Info.plist 用途说明（睡眠/恢复提醒，中文）

## Out of scope
- ContextBuilder 完整聚合（T3）
- RuleEngine / 通知 / Shortcuts

## Acceptance
- [x] 未授权路径不崩溃；UI 提示需授权
- [x] 模拟器：unavailable →「须真机」；available 但空数据 →「无数据」说明
- [x] 只读（Q5）；无写 HealthKit
- [x] `xcodebuild` 模拟器 BUILD SUCCEEDED

## How tested
- Simulator `xcodebuild` build succeeded
- Deny/allow interactive Health sheet not exercised on CI/simulator CLI; code paths cover unavailable / needsAuthorization / empty / failed without force-unwrap crashes. Device confirm still needed by owner.
