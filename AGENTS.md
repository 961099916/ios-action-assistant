# AGENTS.md — 九夏（iOS Action Assistant）

You are helping build the personal iOS app「九夏」(SwiftUI; Bundle ID `com.jiuxialb.AiAssistant`). Product/engineering SSOT lives in the owner's Obsidian vault:
- wiki/tech/ios-action-assistant-dev-spec.md
- wiki/tech/ios-action-assistant-task-cards.md
- wiki/tech/ios-action-assistant-ai-ide-kit.md

In this repo:
- Read AGENTS.md, docs/decisions.md, docs/product-spec-pointer.md first.
- Follow Trellis: .trellis/workflow.md and .trellis/spec/** for the active layer.
- One Trellis task at a time; use the next open card in docs or .trellis/tasks.
- Do not invent product decisions marked 临时默认 — keep them configurable and log in docs/decisions.md.
- Hard limits: no silent background control of other apps; no credit-card module in P0; no compile-time hard dependency on openGym in P0.
- Prefer local HealthKit + rules + notifications + confirm/Shortcuts paths.

Exact Trellis CLI/commands: verify against official docs and this repo's workflow.md before running.
