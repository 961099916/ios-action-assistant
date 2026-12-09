import Foundation

struct WorkoutSummary: Codable, Equatable, Sendable, Identifiable {
    var id: UUID
    var activityType: String
    var start: Date
    var durationSeconds: TimeInterval
    var activeEnergyKcal: Double?

    init(
        id: UUID = UUID(),
        activityType: String,
        start: Date,
        durationSeconds: TimeInterval,
        activeEnergyKcal: Double? = nil
    ) {
        self.id = id
        self.activityType = activityType
        self.start = start
        self.durationSeconds = durationSeconds
        self.activeEnergyKcal = activeEnergyKcal
    }
}

/// Aggregated health snapshot for rules (vault §5.1). openGym is P1 — always nil in P0.
struct HealthContext: Codable, Equatable, Sendable {
    var asOf: Date
    var sleepMinutesLastNight: Int?
    var sleepStart: Date?
    var sleepEnd: Date?
    var deepMinutes: Int?
    var coreOrLightMinutes: Int?
    var remMinutes: Int?
    var awakeMinutes: Int?
    var restingHeartRate: Double?
    var hrvSDNN: Double?
    var stepsToday: Int?
    var activeEnergyTodayKcal: Double?
    var workoutsLast48h: [WorkoutSummary]

    static let empty = HealthContext(
        asOf: .distantPast,
        sleepMinutesLastNight: nil,
        sleepStart: nil,
        sleepEnd: nil,
        deepMinutes: nil,
        coreOrLightMinutes: nil,
        remMinutes: nil,
        awakeMinutes: nil,
        restingHeartRate: nil,
        hrvSDNN: nil,
        stepsToday: nil,
        activeEnergyTodayKcal: nil,
        workoutsLast48h: []
    )

    var hasAnyPrimaryMetric: Bool {
        sleepMinutesLastNight != nil || restingHeartRate != nil
    }
}
