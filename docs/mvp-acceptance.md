# P0 MVP 验收（vault §11.1）

记录日：2026-12-09  
分支 / PR：[`961099916/t0-bootstrap`](https://github.com/961099916/ios-action-assistant/pull/1) @ `39bf9b9`+（T10 本提交）  
自动化：`xcodegen generate && xcodebuild -scheme ActionAssistant -destination 'platform=iOS Simulator,name=iPhone 16' test`

状态说明：`pass` = 工程+单测已覆盖；`partial` = 模拟器/fixture 过、真机步骤待主人确认；`fail` = P0 阻塞（本表无）。

| # | §11.1 要求 | 状态 | 证据 |
| :--- | :--- | :--- | :--- |
| 1 | HealthKit 授权后，恢复/睡眠规则可调度本地通知 | **partial** | 引擎+Planner：`RuleEngineTests`、`ActionPlannerTests`（fixture 上下文可命中 `sleep.short_night` / `recovery.high_rhr`）；设置「评估规则（fixture）」→ `ActionPlanner.plan` → `NotificationService.scheduleRuleHitNotification`。**待主人真机确认**：授权 HealthKit → 有真实睡眠/RHR → 评估或晨间路径出本地通知。模拟器通常无 HK 数据。 |
| 2 | 设置可切换：确认页 **或** Shortcuts | **pass** | `AppSettings.semiAutoPath`；通知 `userInfo.executionPath`；`ActionAssistantApp.handleOpen` 路由 Confirm / `ShortcutsBridge.run`。单测：`ActionPlannerTests.testPlanStampsCurrentExecutionPath`。**真机建议**：设路径 Shortcuts + 默认指令名 → 点通知应前台拉起（须自建同名指令）。 |
| 3 | 无信用卡模块；无 openGym 编译期强依赖 | **pass** | 无 `OpenGym/` 目录；`project.yml` 无 SPM/依赖指向 openGym；源码无信用卡权限/流程。门禁：`MVPAcceptanceGuardTests`。文案仅声明「P0 不做」。 |
| 4 | ≥2 条内置规则可开关（含 short_night + recovery） | **pass** | `builtin-rules.json`：`sleep.short_night`、`recovery.high_rhr`；`RulesView` Toggle → `ruleEnabledOverrides`。门禁 + `RuleEngineTests.testDisabledRuleDoesNotHit`。 |
| 5 | 冷却期内同规则不重复吵；静音尊重 `quietHoursRespect` | **pass** | `ActionPlanner` + `ActionPlannerTests`（cooldown / quiet / respect=false）。设置调试区展示 skip 原因。 |
| 6 | 冷启动设置与规则开关不丢；不声称杀后台仍 100% 触发 | **pass**（文案）+ **pass**（持久化单测） | `AppSettingsStore` → `app-settings.json`；`AppSettingsPersistenceTests` round-trip。README / Settings 写明禁止后台静默、半自动须用户点击。**不**承诺 BackgroundTasks 杀进程后必达。**待主人真机确认**：改路径/关规则 → 杀 App → 冷启动仍在。 |

## 命令（模拟器）

```bash
cd /path/to/ios-action-assistant   # 本 worktree: t0-bootstrap
xcodegen generate
xcodebuild -scheme ActionAssistant \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test
```

关注套件：`RuleEngineTests`、`ActionPlannerTests`、`ShortcutsBridgeTests`、`ConfirmResolutionTests`、`TodaySummaryCopyTests`、`MVPAcceptanceGuardTests`、`AppSettingsPersistenceTests`。

## 真机确认步骤（主人）

1. Xcode 选 Development Team，装到真机；授权 HealthKit + 通知。  
2. 「今日」应出现真实摘要（缺项显示「无数据」，不编造）。  
3. 设置填「默认快捷指令名」并在「快捷指令」自建同名指令；路径切 Shortcuts；发测试通知或评估规则后点通知。  
4. 路径切回「确认页」；再点通知应打开 Confirm。  
5. 规则 Tab 关掉 `sleep.short_night`；评估后不应再为该 ruleId 调度（或 Planner 调试可见跳过）。  
6. 启用静音窗覆盖当前时刻；评估应跳过 `quietHoursRespect=true` 规则。  
7. 杀进程冷启动：半自动路径、快捷指令名、规则开关仍在。

## 已知非阻塞缺口

- 无完整 BGAppRefresh 调度闭环（不挡 §11.1；且文案不承诺保活）。  
- Shortcuts / HealthKit 真机点击路径依赖主人环境。  
- T11 OpenGymClient 为 **P1**，不在本验收范围。

## 结论

P0 工程侧 §11.1：**可合并口径下通过**（1 与 6 的真机点击为 partial / 待确认，无 fail 阻塞项）。T11 不阻塞 T10。
