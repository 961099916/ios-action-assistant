import Foundation
import HealthKit
import Observation

enum HealthConnectionState: Equatable {
    /// Simulator / device without HealthKit.
    case unavailable
    /// User has not tapped authorize yet.
    case needsAuthorization
    case loading
    case ready(HealthOvernightSummary)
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
            return
        }

        if !hasRequestedAuthorization {
            state = .needsAuthorization
            return
        }

        state = .loading
        do {
            let summary = try await client.fetchOvernightSummary()
            if summary.sleepMinutes == nil && summary.restingHeartRateBPM == nil {
                state = .empty(reason: "已请求授权，但未读到昨夜睡眠或静息心率。模拟器通常无数据，请用真机验证。")
            } else {
                state = .ready(summary)
            }
        } catch let error as HealthKitClientError {
            switch error {
            case .healthDataUnavailable:
                state = .unavailable
            default:
                state = .failed(message: error.localizedDescription)
            }
        } catch {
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
                // Privacy: deny vs empty is opaque for read; still mark requested and try refresh.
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
