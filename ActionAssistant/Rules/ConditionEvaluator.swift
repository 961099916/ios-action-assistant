import Foundation

enum ConditionEvaluator {
    static let healthFieldWhitelist: Set<String> = [
        "sleepMinutesLastNight",
        "sleepStart",
        "sleepEnd",
        "deepMinutes",
        "coreOrLightMinutes",
        "remMinutes",
        "awakeMinutes",
        "restingHeartRate",
        "hrvSDNN",
        "stepsToday",
        "activeEnergyTodayKcal",
    ]

    static let settingsFieldWhitelist: Set<String> = [
        "targetSleepMinutes",
        "rhrAlertThresholdBPM",
        "shortSleepThresholdMinutes",
    ]

    static func evaluate(
        _ node: ConditionNode,
        context: HealthContext,
        settings: AppSettings
    ) -> Bool {
        switch node {
        case .and(let children):
            return children.allSatisfy { evaluate($0, context: context, settings: settings) }
        case .or(let children):
            return children.contains { evaluate($0, context: context, settings: settings) }
        case .not(let child):
            return !evaluate(child, context: context, settings: settings)
        case .isNull(let operand):
            return resolve(operand, context: context, settings: settings) == nil
        case .notNull(let operand):
            return resolve(operand, context: context, settings: settings) != nil
        case .between(let value, let low, let high):
            guard
                let number = resolveNumber(value, context: context, settings: settings),
                let lowNumber = resolveNumber(low, context: context, settings: settings),
                let highNumber = resolveNumber(high, context: context, settings: settings)
            else { return false }
            return number >= lowNumber && number <= highNumber
        case .comparison(let op, let left, let right):
            return compare(op: op, left: left, right: right, context: context, settings: settings)
        }
    }

    private static func compare(
        op: String,
        left: Operand,
        right: Operand,
        context: HealthContext,
        settings: AppSettings
    ) -> Bool {
        let leftValue = resolve(left, context: context, settings: settings)
        let rightValue = resolve(right, context: context, settings: settings)

        switch op {
        case "eq":
            return equal(leftValue, rightValue)
        case "neq":
            return !equal(leftValue, rightValue)
        case "lt", "lte", "gt", "gte":
            guard
                let lhs = asNumber(leftValue),
                let rhs = asNumber(rightValue)
            else { return false }
            switch op {
            case "lt": return lhs < rhs
            case "lte": return lhs <= rhs
            case "gt": return lhs > rhs
            case "gte": return lhs >= rhs
            default: return false
            }
        default:
            return false
        }
    }

    private static func equal(_ lhs: Any?, _ rhs: Any?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil):
            return true
        case (nil, _), (_, nil):
            return false
        case let (l as Double, r as Double):
            return l == r
        case let (l as String, r as String):
            return l == r
        case let (l as Bool, r as Bool):
            return l == r
        case let (l as Date, r as Date):
            return l == r
        default:
            if let ln = asNumber(lhs), let rn = asNumber(rhs) {
                return ln == rn
            }
            return false
        }
    }

    private static func resolveNumber(
        _ operand: Operand,
        context: HealthContext,
        settings: AppSettings
    ) -> Double? {
        asNumber(resolve(operand, context: context, settings: settings))
    }

    private static func asNumber(_ value: Any?) -> Double? {
        switch value {
        case let number as Double:
            return number
        case let number as Int:
            return Double(number)
        case let number as Float:
            return Double(number)
        default:
            return nil
        }
    }

    static func resolve(
        _ operand: Operand,
        context: HealthContext,
        settings: AppSettings
    ) -> Any? {
        switch operand {
        case .null:
            return nil
        case .bool(let value):
            return value
        case .number(let value):
            return value
        case .string(let value):
            return value
        case .field(let name):
            guard healthFieldWhitelist.contains(name) else { return nil }
            return healthValue(name, context: context)
        case .settings(let name):
            guard settingsFieldWhitelist.contains(name) else { return nil }
            return settingsValue(name, settings: settings)
        }
    }

    private static func healthValue(_ name: String, context: HealthContext) -> Any? {
        switch name {
        case "sleepMinutesLastNight": return context.sleepMinutesLastNight.map(Double.init)
        case "sleepStart": return context.sleepStart
        case "sleepEnd": return context.sleepEnd
        case "deepMinutes": return context.deepMinutes.map(Double.init)
        case "coreOrLightMinutes": return context.coreOrLightMinutes.map(Double.init)
        case "remMinutes": return context.remMinutes.map(Double.init)
        case "awakeMinutes": return context.awakeMinutes.map(Double.init)
        case "restingHeartRate": return context.restingHeartRate
        case "hrvSDNN": return context.hrvSDNN
        case "stepsToday": return context.stepsToday.map(Double.init)
        case "activeEnergyTodayKcal": return context.activeEnergyTodayKcal
        default: return nil
        }
    }

    private static func settingsValue(_ name: String, settings: AppSettings) -> Any? {
        switch name {
        case "targetSleepMinutes": return Double(settings.targetSleepMinutes)
        case "shortSleepThresholdMinutes": return Double(settings.shortSleepThresholdMinutes)
        case "rhrAlertThresholdBPM": return settings.rhrAlertThresholdBPM
        default: return nil
        }
    }
}
