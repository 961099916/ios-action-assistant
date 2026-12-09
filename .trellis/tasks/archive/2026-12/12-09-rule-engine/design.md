# T4 Design · RuleEngine

## Modules
- `RuleModels` — RuleDefinition / ConditionNode / Operand / RuleHit (Codable DSL aligned to vault §7.2)
- `ConditionEvaluator` — whitelist field/settings paths; ops and/or/not/lt/lte/gt/gte/eq/neq/between/isNull/notNull
- `RuleEngine.evaluate` — local only; respects `isGloballyEnabled` + per-rule overrides
- `RuleCatalog` — loads `builtin-rules.json` from app bundle (no network)
- `RulesView` — toggles write `AppSettings.ruleEnabledOverrides`

## Thresholds (Q4 临时默认)
- `shortSleepThresholdMinutes` default 390
- `rhrAlertThresholdBPM` default 60 (simple threshold until 7-day baseline exists)

## Out of scope
- Notification scheduling / cooldown / quiet-hours enforcement (T5/T8)
- Remote rule delivery
