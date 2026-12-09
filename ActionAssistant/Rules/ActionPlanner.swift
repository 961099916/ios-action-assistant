import Foundation

/// Why a rule was not scheduled (debug-visible; vault §7.5).
enum PlanSkipReason: String, Equatable, Sendable {
    case globallyDisabled
    case quietHours
    case cooldown
    case conditionNotMet
}

struct PlanSkip: Equatable, Sendable, Identifiable {
    var id: String { "\(ruleId)-\(reason.rawValue)-\(detail)" }
    var ruleId: String
    var reason: PlanSkipReason
    var detail: String
}

struct PlanResult: Equatable, Sendable {
    var scheduled: [RuleHit]
    var skipped: [PlanSkip]
    var executionPath: SemiAutoPath
}

/// Dedup / cooldown / quiet hours → notification payload path (vault §7.1 / §7.5 / §8.4).
enum ActionPlanner {
    /// Inclusive start, exclusive end; supports windows that wrap midnight.
    static func isInQuietHours(_ quiet: QuietHours, at date: Date, calendar: Calendar = .current) -> Bool {
        guard quiet.enabled else { return false }
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        let minutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        return quiet.contains(minutesFromMidnight: minutes)
    }

    static func isInCooldown(
        rule: RuleDefinition,
        lastFiredAt: Date?,
        now: Date = Date()
    ) -> Bool {
        guard let lastFiredAt else { return false }
        let elapsed = now.timeIntervalSince(lastFiredAt)
        return elapsed < rule.cooldownHours * 3600
    }

    /// Full pipeline after ContextBuilder: filter quiet/cooldown, then evaluate `when`.
    static func plan(
        rules: [RuleDefinition],
        context: HealthContext,
        settings: AppSettings,
        recentHits: [PersistedRuleHit],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> PlanResult {
        var scheduled: [RuleHit] = []
        var skipped: [PlanSkip] = []

        guard settings.isGloballyEnabled else {
            let skips = rules.map {
                PlanSkip(ruleId: $0.id, reason: .globallyDisabled, detail: "全局开关已关闭")
            }
            return PlanResult(scheduled: [], skipped: skips, executionPath: settings.semiAutoPath)
        }

        let inQuiet = isInQuietHours(settings.quietHours, at: now, calendar: calendar)
        let active = rules
            .filter { $0.isEffectivelyEnabled(overrides: settings.ruleEnabledOverrides) }
            .sorted { $0.priority > $1.priority }

        for rule in active {
            if inQuiet && rule.quietHoursRespect {
                skipped.append(
                    PlanSkip(
                        ruleId: rule.id,
                        reason: .quietHours,
                        detail: "当前处于静音时段且 quietHoursRespect=true"
                    )
                )
                continue
            }

            let last = latestFired(ruleId: rule.id, in: recentHits)
            if isInCooldown(rule: rule, lastFiredAt: last?.firedAt, now: now) {
                let hoursLeft: String
                if let last {
                    let remaining = rule.cooldownHours * 3600 - now.timeIntervalSince(last.firedAt)
                    hoursLeft = String(format: "%.1f", max(remaining, 0) / 3600)
                } else {
                    hoursLeft = "?"
                }
                skipped.append(
                    PlanSkip(
                        ruleId: rule.id,
                        reason: .cooldown,
                        detail: "冷却中（cooldownHours=\(rule.cooldownHours)，约剩 \(hoursLeft)h）"
                    )
                )
                continue
            }

            guard ConditionEvaluator.evaluate(rule.when, context: context, settings: settings) else {
                skipped.append(
                    PlanSkip(ruleId: rule.id, reason: .conditionNotMet, detail: "条件未满足")
                )
                continue
            }

            scheduled.append(
                RuleHit(
                    ruleId: rule.id,
                    title: rule.title,
                    firedAt: now,
                    reasonSummary: renderBody(rule.bodyTemplate, context: context) ?? rule.title,
                    contextSnapshot: context,
                    suggestedActions: resolveActions(rule.actions, settings: settings)
                )
            )
        }

        return PlanResult(
            scheduled: scheduled,
            skipped: skipped,
            executionPath: settings.semiAutoPath
        )
    }

    static func latestFired(ruleId: String, in hits: [PersistedRuleHit]) -> PersistedRuleHit? {
        hits
            .filter { $0.ruleId == ruleId }
            .max(by: { $0.firedAt < $1.firedAt })
    }

    /// Resolve `{{settings.defaultShortcutName}}` placeholders on actions.
    static func resolveActions(_ actions: [ActionSpec], settings: AppSettings) -> [ActionSpec] {
        actions.map { action in
            var copy = action
            if copy.shortcutName == "{{settings.defaultShortcutName}}" {
                copy.shortcutName = settings.defaultShortcutName
            }
            return copy
        }
    }

    private static func renderBody(_ template: String?, context: HealthContext) -> String? {
        guard var text = template else { return nil }
        if let sleep = context.sleepMinutesLastNight {
            text = text.replacingOccurrences(of: "{{sleepMinutesLastNight}}", with: String(sleep))
        }
        if let rhr = context.restingHeartRate {
            text = text.replacingOccurrences(of: "{{restingHeartRate}}", with: String(format: "%.0f", rhr))
        }
        return text
    }
}

extension QuietHours {
    func contains(minutesFromMidnight minutes: Int) -> Bool {
        guard enabled else { return false }
        let start = startMinutes
        let end = endMinutes
        if start == end {
            return true
        }
        if start < end {
            return minutes >= start && minutes < end
        }
        // Wraps midnight (e.g. 22:00 → 07:00).
        return minutes >= start || minutes < end
    }
}
