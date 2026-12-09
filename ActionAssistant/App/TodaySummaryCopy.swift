import Foundation

/// Honest Today-tab copy (US-02 / vault §9). Never invents missing metrics or openGym/credit text.
enum TodaySummaryCopy {
    static func sleepValue(_ minutes: Int?) -> String {
        guard let minutes else { return "无数据" }
        let hours = minutes / 60
        let mins = minutes % 60
        if mins == 0 { return "\(hours) 小时" }
        return "\(hours) 小时 \(mins) 分"
    }

    static func sleepNote(_ minutes: Int?) -> String? {
        guard minutes == nil else { return nil }
        return "缺少昨夜睡眠，短睡规则不会触发（不会编造时长）。"
    }

    static func rhrValue(_ bpm: Double?) -> String {
        guard let bpm else { return "无数据" }
        return String(format: "%.0f bpm", bpm)
    }

    static func rhrNote(_ bpm: Double?) -> String? {
        guard bpm == nil else { return nil }
        return "缺少静息心率，偏高提醒规则不会触发。"
    }

    static func hrvValue(_ hrv: Double?) -> String {
        guard let hrv else { return "无数据" }
        return String(format: "%.0f ms", hrv)
    }

    static func hrvNote(_ hrv: Double?) -> String? {
        guard hrv == nil else { return nil }
        return "未采集到 HRV；不推断第三方恢复分（Q12）。"
    }

    static func stageSummary(_ context: HealthContext) -> String? {
        var parts: [String] = []
        if let deep = context.deepMinutes { parts.append("深\(deep)") }
        if let core = context.coreOrLightMinutes { parts.append("浅\(core)") }
        if let rem = context.remMinutes { parts.append("REM\(rem)") }
        if let awake = context.awakeMinutes { parts.append("醒\(awake)") }
        guard !parts.isEmpty else { return nil }
        return parts.joined(separator: " · ") + " 分"
    }

    /// Cheap “规则依据” lines for the Today tab.
    static func ruleBasisHints(context: HealthContext, settings: AppSettings) -> [String] {
        var lines: [String] = []
        let sleepThreshold = settings.shortSleepThresholdMinutes
        if let sleep = context.sleepMinutesLastNight {
            if sleep < sleepThreshold {
                lines.append("睡眠 \(sleep) 分 < 偏短阈值 \(sleepThreshold) 分 → 可能触发「睡眠偏短」。")
            } else {
                lines.append("睡眠 \(sleep) 分 ≥ 偏短阈值 \(sleepThreshold) 分 → 「睡眠偏短」不触发。")
            }
        } else {
            lines.append("无睡眠数据 → 「睡眠偏短」跳过。")
        }

        let rhrThreshold = Int(settings.rhrAlertThresholdBPM.rounded())
        if let rhr = context.restingHeartRate {
            let rounded = Int(rhr.rounded())
            if rhr > settings.rhrAlertThresholdBPM {
                lines.append("静息心率 \(rounded) bpm > 阈值 \(rhrThreshold) → 可能触发「静息心率偏高」。")
            } else {
                lines.append("静息心率 \(rounded) bpm ≤ 阈值 \(rhrThreshold) → 「静息心率偏高」不触发。")
            }
        } else {
            lines.append("无静息心率 → 「静息心率偏高」跳过。")
        }

        if context.hrvSDNN == nil {
            lines.append("无 HRV → 不编造恢复分；当前内置规则亦不依赖 HRV。")
        }

        if !settings.isGloballyEnabled {
            lines.append("全局提醒已暂停，即使条件命中也不会调度通知。")
        }

        return lines
    }

    static func emptyAuthorizedReason(hasSleep: Bool, hasRHR: Bool) -> String {
        switch (hasSleep, hasRHR) {
        case (false, false):
            return "已授权，但未读到昨夜睡眠与静息心率。模拟器通常无真实健康数据，请用真机查看；不会用虚构数字填充。"
        case (false, true):
            return "已授权，有静息心率，但缺少昨夜睡眠。"
        case (true, false):
            return "已授权，有睡眠，但缺少静息心率。"
        case (true, true):
            return "已授权，但主指标仍为空。"
        }
    }
}
