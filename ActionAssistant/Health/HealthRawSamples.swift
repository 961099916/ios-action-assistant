import Foundation

enum SleepStageKind: String, Codable, Sendable {
    case inBed
    case awake
    case asleepUnspecified
    case asleepCore
    case asleepDeep
    case asleepREM
    case unknown
}

struct SleepIntervalSample: Codable, Equatable, Sendable {
    var start: Date
    var end: Date
    var stage: SleepStageKind
}

struct QuantitySamplePoint: Codable, Equatable, Sendable {
    var date: Date
    var value: Double
}

/// Platform-agnostic raw inputs for ContextBuilder (fixtures + HealthKit mapping).
struct HealthRawSnapshot: Codable, Equatable, Sendable {
    var asOf: Date
    var sleepIntervals: [SleepIntervalSample]
    var restingHeartRateSamples: [QuantitySamplePoint]
    var hrvSDNNSamples: [QuantitySamplePoint]
    var stepsToday: Int?
    var activeEnergyTodayKcal: Double?
    var workoutsLast48h: [WorkoutSummary]

    init(
        asOf: Date,
        sleepIntervals: [SleepIntervalSample] = [],
        restingHeartRateSamples: [QuantitySamplePoint] = [],
        hrvSDNNSamples: [QuantitySamplePoint] = [],
        stepsToday: Int? = nil,
        activeEnergyTodayKcal: Double? = nil,
        workoutsLast48h: [WorkoutSummary] = []
    ) {
        self.asOf = asOf
        self.sleepIntervals = sleepIntervals
        self.restingHeartRateSamples = restingHeartRateSamples
        self.hrvSDNNSamples = hrvSDNNSamples
        self.stepsToday = stepsToday
        self.activeEnergyTodayKcal = activeEnergyTodayKcal
        self.workoutsLast48h = workoutsLast48h
    }
}
