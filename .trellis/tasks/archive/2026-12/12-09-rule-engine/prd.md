# T4 · RuleEngine + 内置规则 JSON

## Goal
Local ConditionAST RuleEngine; built-in `sleep.short_night` + `recovery.high_rhr`; Rules UI toggles persist; unit tests for operators / trigger / disable.

## Acceptance
- [x] Fixture short-night / high-RHR trigger and non-trigger
- [x] Disabled rule does not hit; global off skips all
- [x] No remote rule fetch (Bundle JSON only)
- [x] xcodebuild test SUCCEEDED
- [x] Q1/Q7 already 已裁定 on branch
