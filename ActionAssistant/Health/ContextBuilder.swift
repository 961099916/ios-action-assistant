import Foundation

enum ContextBuilder {
    /// Aggregate raw samples into HealthContext. Missing fields stay nil; missing HRV never throws.
    static func build(
        from raw: HealthRawSnapshot,
        calendar: Calendar = .current
    ) -> HealthContext {
        let window = overnightWindow(for: raw.asOf, calendar: calendar)
        let sleep = aggregateSleep(raw.sleepIntervals, window: window)

        let rhr = latestValue(in: raw.restingHeartRateSamples, onOrBefore: raw.asOf)
        let hrv = latestValue(in: raw.hrvSDNNSamples, onOrBefore: raw.asOf)

        return HealthContext(
            asOf: raw.asOf,
            sleepMinutesLastNight: sleep.totalAsleepMinutes,
            sleepStart: sleep.sleepStart,
            sleepEnd: sleep.sleepEnd,
            deepMinutes: sleep.deepMinutes,
            coreOrLightMinutes: sleep.coreOrLightMinutes,
            remMinutes: sleep.remMinutes,
            awakeMinutes: sleep.awakeMinutes,
            restingHeartRate: rhr,
            hrvSDNN: hrv,
            stepsToday: raw.stepsToday,
            activeEnergyTodayKcal: raw.activeEnergyTodayKcal,
            workoutsLast48h: raw.workoutsLast48h
        )
    }

    /// Previous local noon → next local noon covering "last night".
    static func overnightWindow(for asOf: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let startOfToday = calendar.startOfDay(for: asOf)
        let start = calendar.date(byAdding: .hour, value: -12, to: startOfToday)
            ?? startOfToday.addingTimeInterval(-12 * 3600)
        let end = calendar.date(byAdding: .hour, value: 12, to: startOfToday)
            ?? asOf
        return (start, end)
    }

    // MARK: - Sleep

    private struct SleepAggregation {
        var totalAsleepMinutes: Int?
        var sleepStart: Date?
        var sleepEnd: Date?
        var deepMinutes: Int?
        var coreOrLightMinutes: Int?
        var remMinutes: Int?
        var awakeMinutes: Int?
    }

    private static func aggregateSleep(
        _ intervals: [SleepIntervalSample],
        window: (start: Date, end: Date)
    ) -> SleepAggregation {
        var deep: TimeInterval = 0
        var core: TimeInterval = 0
        var rem: TimeInterval = 0
        var awake: TimeInterval = 0
        var asleepStart: Date?
        var asleepEnd: Date?

        for interval in intervals {
            let start = max(interval.start, window.start)
            let end = min(interval.end, window.end)
            guard end > start else { continue }
            let duration = end.timeIntervalSince(start)

            switch interval.stage {
            case .asleepDeep:
                deep += duration
                asleepStart = minDate(asleepStart, start)
                asleepEnd = maxDate(asleepEnd, end)
            case .asleepCore, .asleepUnspecified:
                core += duration
                asleepStart = minDate(asleepStart, start)
                asleepEnd = maxDate(asleepEnd, end)
            case .asleepREM:
                rem += duration
                asleepStart = minDate(asleepStart, start)
                asleepEnd = maxDate(asleepEnd, end)
            case .awake:
                awake += duration
            case .inBed, .unknown:
                break
            }
        }

        let totalAsleep = deep + core + rem
        guard totalAsleep > 0 || awake > 0 else {
            return SleepAggregation()
        }

        return SleepAggregation(
            totalAsleepMinutes: totalAsleep > 0 ? minutes(totalAsleep) : nil,
            sleepStart: asleepStart,
            sleepEnd: asleepEnd,
            deepMinutes: deep > 0 ? minutes(deep) : nil,
            coreOrLightMinutes: core > 0 ? minutes(core) : nil,
            remMinutes: rem > 0 ? minutes(rem) : nil,
            awakeMinutes: awake > 0 ? minutes(awake) : nil
        )
    }

    private static func latestValue(in samples: [QuantitySamplePoint], onOrBefore asOf: Date) -> Double? {
        samples
            .filter { $0.date <= asOf }
            .max(by: { $0.date < $1.date })?
            .value
    }

    private static func minutes(_ seconds: TimeInterval) -> Int {
        Int((seconds / 60).rounded())
    }

    private static func minDate(_ lhs: Date?, _ rhs: Date) -> Date {
        guard let lhs else { return rhs }
        return min(lhs, rhs)
    }

    private static func maxDate(_ lhs: Date?, _ rhs: Date) -> Date {
        guard let lhs else { return rhs }
        return max(lhs, rhs)
    }
}
