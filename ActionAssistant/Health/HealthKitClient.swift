import Foundation
import HealthKit

/// Coarse overnight summary from raw HealthKit queries (full aggregation → T3 ContextBuilder).
struct HealthOvernightSummary: Equatable, Sendable {
    var sleepMinutes: Int?
    var restingHeartRateBPM: Double?
    var hrvSDNNMilliseconds: Double?
    var queriedAt: Date
}

enum HealthKitClientError: LocalizedError, Equatable {
    case healthDataUnavailable
    case authorizationFailed(String)
    case queryFailed(String)

    var errorDescription: String? {
        switch self {
        case .healthDataUnavailable:
            return "此环境不支持 HealthKit（模拟器通常无健康数据，请使用真机）。"
        case .authorizationFailed(let message):
            return "授权失败：\(message)"
        case .queryFailed(let message):
            return "读取失败：\(message)"
        }
    }
}

/// Read-only HealthKit access for MVP sleep + resting heart rate (Q5: no writes).
actor HealthKitClient {
    private let store: HKHealthStore?

    init(store: HKHealthStore? = nil) {
        if HKHealthStore.isHealthDataAvailable() {
            self.store = store ?? HKHealthStore()
        } else {
            self.store = nil
        }
    }

    var isHealthDataAvailable: Bool {
        store != nil
    }

    static var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = []
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleep)
        }
        if let rhr = HKObjectType.quantityType(forIdentifier: .restingHeartRate) {
            types.insert(rhr)
        }
        if let hrv = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) {
            types.insert(hrv)
        }
        return types
    }

    func requestReadAuthorization() async throws {
        guard let store else { throw HealthKitClientError.healthDataUnavailable }
        do {
            try await store.requestAuthorization(toShare: [], read: Self.readTypes)
        } catch {
            throw HealthKitClientError.authorizationFailed(error.localizedDescription)
        }
    }

    /// Fetches last-night sleep minutes + latest resting HR / HRV when present.
    func fetchOvernightSummary(now: Date = Date()) async throws -> HealthOvernightSummary {
        guard let store else { throw HealthKitClientError.healthDataUnavailable }

        async let sleep = fetchSleepMinutes(store: store, now: now)
        async let rhr = fetchLatestQuantity(
            store: store,
            identifier: .restingHeartRate,
            unit: HKUnit.count().unitDivided(by: .minute()),
            lookbackDays: 7,
            now: now
        )
        async let hrv = fetchLatestQuantity(
            store: store,
            identifier: .heartRateVariabilitySDNN,
            unit: HKUnit.secondUnit(with: .milli),
            lookbackDays: 7,
            now: now
        )

        return try await HealthOvernightSummary(
            sleepMinutes: sleep,
            restingHeartRateBPM: rhr,
            hrvSDNNMilliseconds: hrv,
            queriedAt: now
        )
    }

    // MARK: - Private queries

    private func fetchSleepMinutes(store: HKHealthStore, now: Date) async throws -> Int? {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return nil
        }

        let calendar = Calendar.current
        // Window: previous local noon → next local noon covering "last night".
        let startOfToday = calendar.startOfDay(for: now)
        let windowStart = calendar.date(byAdding: .hour, value: -12, to: startOfToday) ?? startOfToday.addingTimeInterval(-12 * 3600)
        let windowEnd = calendar.date(byAdding: .hour, value: 12, to: startOfToday) ?? now

        let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: windowEnd, options: .strictStartDate)

        let samples: [HKCategorySample] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
            ) { _, results, error in
                if let error {
                    continuation.resume(throwing: HealthKitClientError.queryFailed(error.localizedDescription))
                    return
                }
                continuation.resume(returning: (results as? [HKCategorySample]) ?? [])
            }
            store.execute(query)
        }

        let asleepValues: Set<Int> = [
            HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            HKCategoryValueSleepAnalysis.asleepCore.rawValue,
            HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
            HKCategoryValueSleepAnalysis.asleepREM.rawValue,
        ]

        var totalSeconds: TimeInterval = 0
        for sample in samples where asleepValues.contains(sample.value) {
            let start = max(sample.startDate, windowStart)
            let end = min(sample.endDate, windowEnd)
            if end > start {
                totalSeconds += end.timeIntervalSince(start)
            }
        }

        guard totalSeconds > 0 else { return nil }
        return Int((totalSeconds / 60).rounded())
    }

    private func fetchLatestQuantity(
        store: HKHealthStore,
        identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        lookbackDays: Int,
        now: Date
    ) async throws -> Double? {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else {
            return nil
        }

        let start = Calendar.current.date(byAdding: .day, value: -lookbackDays, to: now) ?? now.addingTimeInterval(-Double(lookbackDays) * 86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: .strictEndDate)

        let sample: HKQuantitySample? = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: quantityType,
                predicate: predicate,
                limit: 1,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
            ) { _, results, error in
                if let error {
                    continuation.resume(throwing: HealthKitClientError.queryFailed(error.localizedDescription))
                    return
                }
                continuation.resume(returning: results?.first as? HKQuantitySample)
            }
            store.execute(query)
        }

        return sample?.quantity.doubleValue(for: unit)
    }
}
