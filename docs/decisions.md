# Decisions — iOS Action Assistant

## How to use
- Status: 临时默认（规格建议值） | 已裁定 | 废弃
- Change a row → bump "Updated"; do not delete history (add a dated note under the row).

Updated: 2026-12-09 (T0 bootstrap)

## Open / provisional (from vault §13)

| ID | Topic | Status | Current value | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Q1 | App display name / Bundle ID | 临时默认（规格建议值） | 显示名「行动助手」；Bundle ID `com.jiahao.ActionAssistant`；Target/Scheme `ActionAssistant` | XcodeGen/T0 创建值；仍需主人确认显示名与 Bundle ID |
| Q2 | Minimum iOS | 临时默认（规格建议值） | iOS 17+ | AlarmKit → P1 |
| Q3 | Storage | 临时默认（规格建议值） | JSON + Codable（规则少）；命中日志同目录 | |
| Q4 | Sleep/recovery thresholds | 临时默认（规格建议值） | 见主规格 §7.4 | Settings 可改 |
| Q5 | Write HealthKit in MVP | 临时默认（规格建议值） | 否（只读） | |
| Q6 | Ship Shortcuts template | 临时默认（规格建议值） | 安装说明 + 动作列表；不依赖私有 API 装指令 | |
| Q7 | Distribution | 临时默认（规格建议值） | 开发期真机；长期建议付费开发者账号 | 需主人确认 Personal Team vs 付费账号 / TestFlight |
| Q8 | P1 openGym auth/resources | 临时默认（规格建议值） | 只读今日计划+最近训练；鉴权随实例 | P0 不实现 |
| Q9 | Confirm-page action whitelist | 临时默认（规格建议值） | 标记已确认 + 可选跑 Shortcuts | 无地图/支付 |
| Q10 | Localization | 临时默认（规格建议值） | P0 仅中文 | |
| Q11 | Notification badge / critical | 临时默认（规格建议值） | alert+sound；badge 关；无 critical | |
| Q12 | Third-party recovery score | 临时默认（规格建议值） | 只用 HK 原始指标代理 | |
| Q13 | Sync desktop health_daily.csv | 临时默认（规格建议值） | 不同步；App 直连 HealthKit | |

## Settled (append below)

<!-- Example
### YYYY-MM-DD — Q2 Minimum iOS
- Status: 已裁定
- Value: iOS 17+
- Why: …
-->
