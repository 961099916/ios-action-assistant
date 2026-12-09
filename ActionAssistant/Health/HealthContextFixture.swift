import Foundation

enum HealthContextFixture {
    /// Fixed overnight fixture: 7h sleep with stages + RHR + HRV.
    static func overnightWithHRV(asOf: Date? = nil) -> HealthRawSnapshot {
        let calendar = Calendar(identifier: .gregorian)
        let day = asOf ?? calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 10))!
        let startOfDay = calendar.startOfDay(for: day)

        func time(dayOffset: Int, hour: Int, minute: Int) -> Date {
            let base = calendar.date(byAdding: .day, value: dayOffset, to: startOfDay)!
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: base)!
        }

        // 23:00 → 06:15 non-overlapping: deep 90 + core 225 + awake 15 + rem 90 = 420 asleep + 15 awake
        let intervals: [SleepIntervalSample] = [
            .init(start: time(dayOffset: -1, hour: 23, minute: 0), end: time(dayOffset: 0, hour: 0, minute: 30), stage: .asleepDeep),
            .init(start: time(dayOffset: 0, hour: 0, minute: 30), end: time(dayOffset: 0, hour: 4, minute: 15), stage: .asleepCore),
            .init(start: time(dayOffset: 0, hour: 4, minute: 15), end: time(dayOffset: 0, hour: 4, minute: 30), stage: .awake),
            .init(start: time(dayOffset: 0, hour: 4, minute: 30), end: time(dayOffset: 0, hour: 6, minute: 0), stage: .asleepREM),
        ]

        return HealthRawSnapshot(
            asOf: day,
            sleepIntervals: intervals,
            restingHeartRateSamples: [
                .init(date: time(dayOffset: 0, hour: 6, minute: 5), value: 54),
            ],
            hrvSDNNSamples: [
                .init(date: time(dayOffset: 0, hour: 6, minute: 10), value: 42),
            ],
            stepsToday: 1200,
            activeEnergyTodayKcal: 180,
            workoutsLast48h: []
        )
    }

    /// Same sleep + RHR, but no HRV samples (must not throw).
    static func overnightWithoutHRV(asOf: Date? = nil) -> HealthRawSnapshot {
        var raw = overnightWithHRV(asOf: asOf)
        raw.hrvSDNNSamples = []
        return raw
    }

    static func expectedMinutesWithHRV() -> (
        sleep: Int,
        deep: Int,
        core: Int,
        rem: Int,
        awake: Int,
        rhr: Double,
        hrv: Double
    ) {
        // deep 90 + core 225 + rem 90 = 405; awake 15
        (405, 90, 225, 90, 15, 54, 42)
    }

    static func encodeJSON(_ raw: HealthRawSnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(raw)
    }

    static func decodeJSON(_ data: Data) throws -> HealthRawSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(HealthRawSnapshot.self, from: data)
    }
}
