# T1 · App 壳 + Settings 壳 (stub / PRD ready)

## Goal
SwiftUI Tab：今日 / 规则 / 设置；设置页有总开关、半自动路径枚举占位、静音时段占位。

## In scope
- `App/` 入口与三 Tab 导航
- `Settings/` UI + `AppSettings` 模型桩；改动能暂时持久化（按 Q3 JSON 临时默认）
- 无 HealthKit 也能跑

## Out of scope
- HealthKit 授权与读数（T2）
- 规则引擎（T4）、通知（T5）

## Inputs
- 主规格 §3.1、§8.4、§10#1；`docs/decisions.md` Q1/Q10
- Depends on T0

## Outputs
- Tab shell + Settings persistence stub paths under `ActionAssistant/`

## Acceptance
- [ ] 三 Tab 可切换
- [ ] 设置改动能暂时持久化
- [ ] 无 HealthKit 也能跑

## Non-negotiables
- 半自动路径仅为占位枚举；不实现执行
- 临时默认保持可配置
