import Foundation
import HealthKit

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

/// Read-only HealthKit access (Q5: no writes). Aggregates via ContextBuilder.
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

    /// Fetches raw samples and builds HealthContext (missing HRV stays nil).
    func fetchHealthContext(now: Date = Date()) async throws -> HealthContext {
        let raw = try await fetchRawSnapshot(now: now)
        return ContextBuilder.build(from: raw)
    }

    func fetchRawSnapshot(now: Date = Date()) async throws -> HealthRawSnapshot {
        guard let store else { throw HealthKitClientError.healthDataUnavailable }

        let window = ContextBuilder.overnightWindow(for: now)
        async let sleep = fetchSleepIntervals(store: store, windowStart: window.start, windowEnd: window.end)
        async let rhr = fetchQuantityPoints(
            store: store,
            identifier: .restingHeartRate,
            unit: HKUnit.count().unitDivided(by: .minute()),
            lookbackDays: 7,
            now: now
        )
        async let hrv = fetchQuantityPoints(
            store: store,
            identifier: .heartRateVariabilitySDNN,
            unit: HKUnit.secondUnit(with: .milli),
            lookbackDays: 7,
            now: now
        )

        return try await HealthRawSnapshot(
            asOf: now,
            sleepIntervals: sleep,
            restingHeartRateSamples: rhr,
            hrvSDNNSamples: hrv,
            stepsToday: nil,
            activeEnergyTodayKcal: nil,
            workoutsLast48h: []
        )
    }

    // MARK: - Private queries

    private func fetchSleepIntervals(
        store: HKHealthStore,
        windowStart: Date,
        windowEnd: Date
    ) async throws -> [SleepIntervalSample] {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return []
        }

        let predicate = HKQuery.predicateForSamples(
            withStart: windowStart,
            end: windowEnd,
            options: .strictStartDate
        )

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

        return samples.map { sample in
            SleepIntervalSample(
                start: sample.startDate,
                end: sample.endDate,
                stage: mapSleepStage(sample.value)
            )
        }
    }

    private func mapSleepStage(_ value: Int) -> SleepStageKind {
        switch value {
        case HKCategoryValueSleepAnalysis.inBed.rawValue:
            return .inBed
        case HKCategoryValueSleepAnalysis.awake.rawValue:
            return .awake
        case HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue:
            return .asleepUnspecified
        case HKCategoryValueSleepAnalysis.asleepCore.rawValue:
            return .asleepCore
        case HKCategoryValueSleepAnalysis.asleepDeep.rawValue:
            return .asleepDeep
        case HKCategoryValueSleepAnalysis.asleepREM.rawValue:
            return .asleepREM
        default:
            return .unknown
        }
    }

    private func fetchQuantityPoints(
        store: HKHealthStore,
        identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        lookbackDays: Int,
        now: Date
    ) async throws -> [QuantitySamplePoint] {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else {
            return []
        }

        let start = Calendar.current.date(byAdding: .day, value: -lookbackDays, to: now)
            ?? now.addingTimeInterval(-Double(lookbackDays) * 86400)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: .strictEndDate)

        let samples: [HKQuantitySample] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: quantityType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
            ) { _, results, error in
                if let error {
                    continuation.resume(throwing: HealthKitClientError.queryFailed(error.localizedDescription))
                    return
                }
                continuation.resume(returning: (results as? [HKQuantitySample]) ?? [])
            }
            store.execute(query)
        }

        return samples.map { sample in
            QuantitySamplePoint(
                date: sample.endDate,
                value: sample.quantity.doubleValue(for: unit)
            )
        }
    }
}
