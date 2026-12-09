# T0 · Bootstrap repo + Xcode + Trellis

## Goal
Local path opens an empty SwiftUI App in Xcode; private GitHub remote has the branch/PR; AI has `AGENTS.md`, Trellis, and `docs/decisions.md`.

## In scope
- XcodeGen `ActionAssistant.xcodeproj` (SwiftUI, iOS 17+, HealthKit entitlements scaffold)
- Source groups: App/Health/Rules/Notifications/Confirm/Shortcuts/Settings/Storage
- `.gitignore`, README, AGENTS.md, docs/decisions.md, docs/product-spec-pointer.md
- `trellis init --cursor`; project spec layers; T0/T1 task mapping
- Commit, push, open PR to `main`; simulator `xcodebuild` check

## Out of scope
- T1 Tab UI / Settings persistence beyond empty App template
- HealthKit runtime code, rules, notifications business logic
- Credit-card / openGym modules

## Inputs
- Vault kit §1–4; task card T0; dev-spec §4/§10/§11/§13

## Outputs
- `ActionAssistant.xcodeproj`, `ActionAssistant/**`, docs, `.trellis/**`, PR

## Acceptance
- [x] Xcode / `xcodebuild` builds empty App (simulator)
- [x] `docs/decisions.md` has Q1–Q13 as 临时默认; Q1 Bundle ID filled provisionally
- [x] `.trellis/` present after official `trellis init --cursor`
- [x] Next open card is T1
- [x] Working tree clean after push/PR

## Non-negotiables
- No silent background control of other apps
- §13 stays 临时默认; flag Q1/Q7 for owner
