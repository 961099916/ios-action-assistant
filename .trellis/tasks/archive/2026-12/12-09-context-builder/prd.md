# T3 · ContextBuilder

## Goal
Raw HealthKit samples → `HealthContext` aggregation; missing fields optional; fixtures + unit tests for sleep/RHR/HRV; missing HRV must not throw.

## Outputs
- `Health/HealthContext.swift`, `HealthRawSamples.swift`, `ContextBuilder.swift`, `HealthContextFixture.swift`
- `ActionAssistantTests/ContextBuilderTests.swift`
- Today tab displays `HealthContext` when ready

## Acceptance
- [x] Fixture sleep / RHR / HRV assertions pass (4 tests)
- [x] No HRV → nil, no throw
- [x] Today prefers HealthContext
- [x] `xcodebuild` build + test SUCCEEDED on simulator
