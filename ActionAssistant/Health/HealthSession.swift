import Foundation
import HealthKit
import Observation

enum HealthConnectionState: Equatable {
    case unavailable
    case needsAuthorization
    case loading
    case ready(HealthContext)
    case empty(reason: String)
    case failed(message: String)

    var statusLabel: String {
        switch self {
        case .unavailable:
            return "须真机"
        case .needsAuthorization:
            return "未授权"
        case .loading:
            return "读取中"
        case .ready:
            return "已连接"
        case .empty:
            return "无数据"
        case .failed:
            return "出错"
        }
    }
}

@Observable
@MainActor
final class HealthSession {
    private let client: HealthKitClient
    private let defaults: UserDefaults
    private let requestedKey = "healthkit.hasRequestedReadAuthorization"

    private(set) var state: HealthConnectionState
    private(set) var isRequesting = false
    /// Latest aggregated context when ready (for T4+ consumers).
    private(set) var context: HealthContext?

    var hasRequestedAuthorization: Bool {
        defaults.bool(forKey: requestedKey)
    }

    init(client: HealthKitClient = HealthKitClient(), defaults: UserDefaults = .standard) {
        self.client = client
        self.defaults = defaults
        if HKHealthStore.isHealthDataAvailable() {
            self.state = defaults.bool(forKey: requestedKey) ? .loading : .needsAuthorization
        } else {
            self.state = .unavailable
        }
    }

    func refresh() async {
        guard await client.isHealthDataAvailable else {
            state = .unavailable
            context = nil
            return
        }

        if !hasRequestedAuthorization {
            state = .needsAuthorization
            context = nil
            return
        }

        state = .loading
        do {
            let built = try await client.fetchHealthContext()
            context = built
            if built.hasAnyPrimaryMetric {
                state = .ready(built)
            } else {
                state = .empty(
                    reason: TodaySummaryCopy.emptyAuthorizedReason(
                        hasSleep: built.sleepMinutesLastNight != nil,
                        hasRHR: built.restingHeartRate != nil
                    )
                )
            }
        } catch let error as HealthKitClientError {
            context = nil
            switch error {
            case .healthDataUnavailable:
                state = .unavailable
            default:
                state = .failed(message: error.localizedDescription)
            }
        } catch {
            context = nil
            state = .failed(message: error.localizedDescription)
        }
    }

    func requestAuthorizationAndRefresh() async {
        guard await client.isHealthDataAvailable else {
            state = .unavailable
            return
        }

        isRequesting = true
        defer { isRequesting = false }

        do {
            try await client.requestReadAuthorization()
            defaults.set(true, forKey: requestedKey)
            await refresh()
        } catch let error as HealthKitClientError {
            defaults.set(true, forKey: requestedKey)
            switch error {
            case .healthDataUnavailable:
                state = .unavailable
            default:
                await refresh()
                if case .failed = state { return }
                if case .empty = state { return }
                if case .ready = state { return }
                state = .failed(message: error.localizedDescription)
            }
        } catch {
            defaults.set(true, forKey: requestedKey)
            state = .failed(message: error.localizedDescription)
        }
    }
}
