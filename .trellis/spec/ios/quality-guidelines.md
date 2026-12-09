# Quality (iOS)

- Empty / bootstrap App must build with `xcodebuild` for an iOS Simulator destination.
- Prefer `#Preview` for SwiftUI shells; unit tests for RuleEngine / ContextBuilder when those modules land.
- Simulator: no real HealthKit data — use fixtures and clear empty states.
- Never promise silent background control of other apps.
