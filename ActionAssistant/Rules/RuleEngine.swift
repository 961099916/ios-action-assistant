import Foundation

enum RuleEngine {
    /// Evaluate local rules only (no remote fetch). Skips disabled rules and global-off.
    static func evaluate(
        rules: [RuleDefinition],
        context: HealthContext,
        settings: AppSettings,
        now: Date = Date()
    ) -> [RuleHit] {
        guard settings.isGloballyEnabled else { return [] }

        let active = rules
            .filter { $0.isEffectivelyEnabled(overrides: settings.ruleEnabledOverrides) }
            .sorted { $0.priority > $1.priority }

        var hits: [RuleHit] = []
        for rule in active {
            // Quiet hours / cooldown are ActionPlanner concerns (T8); T4 only evaluates `when`.
            guard ConditionEvaluator.evaluate(rule.when, context: context, settings: settings) else {
                continue
            }
            hits.append(
                RuleHit(
                    ruleId: rule.id,
                    title: rule.title,
                    firedAt: now,
                    reasonSummary: renderBody(rule.bodyTemplate, context: context) ?? rule.title,
                    contextSnapshot: context,
                    suggestedActions: rule.actions
                )
            )
        }
        return hits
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
