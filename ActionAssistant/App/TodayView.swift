import SwiftUI

struct TodayView: View {
    let isGloballyEnabled: Bool
    @Bindable var healthSession: HealthSession

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日摘要")
                        .font(.headline)
                    summaryBody
                }
                .padding(.vertical, 4)
            }

            Section {
                LabeledContent("规则与提醒") {
                    Text(isGloballyEnabled ? "已启用" : "已暂停")
                        .foregroundStyle(isGloballyEnabled ? .primary : .secondary)
                }
                LabeledContent("健康数据") {
                    Text(healthSession.state.statusLabel)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("状态")
            }

            Section {
                authorizationControls
            } header: {
                Text("HealthKit")
            } footer: {
                Text("只读睡眠与静息心率等（Q5）。完整聚合在 T3；模拟器请看「须真机 / 无数据」空态。")
            }
        }
        .navigationTitle("今日")
        .task {
            await healthSession.refresh()
        }
        .refreshable {
            await healthSession.refresh()
        }
    }

    @ViewBuilder
    private var summaryBody: some View {
        switch healthSession.state {
        case .unavailable:
            Text("当前环境无 HealthKit。模拟器通常无法提供真实睡眠/心率，请用真机授权后查看。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .needsAuthorization:
            Text("尚未请求健康数据授权。授权后将显示昨夜睡眠与静息心率粗摘要。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .loading:
            HStack(spacing: 8) {
                ProgressView()
                Text("正在读取健康数据…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        case .ready(let summary):
            VStack(alignment: .leading, spacing: 6) {
                metricRow("昨夜睡眠", value: formatSleep(summary.sleepMinutes))
                metricRow("静息心率", value: formatRHR(summary.restingHeartRateBPM))
                if let hrv = summary.hrvSDNNMilliseconds {
                    metricRow("HRV SDNN", value: String(format: "%.0f ms", hrv))
                }
            }
        case .empty(let reason):
            Text(reason)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .failed(let message):
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.red)
        }
    }

    @ViewBuilder
    private var authorizationControls: some View {
        Button {
            Task { await healthSession.requestAuthorizationAndRefresh() }
        } label: {
            if healthSession.isRequesting {
                HStack {
                    ProgressView()
                    Text("请求授权中…")
                }
            } else {
                Text(healthSession.hasRequestedAuthorization ? "重新请求授权并刷新" : "授权读取健康数据")
            }
        }
        .disabled(healthSession.isRequesting || {
            if case .unavailable = healthSession.state { return true }
            return false
        }())

        Button("刷新摘要") {
            Task { await healthSession.refresh() }
        }
        .disabled({
            if case .unavailable = healthSession.state { return true }
            if case .needsAuthorization = healthSession.state { return true }
            return healthSession.isRequesting
        }())
    }

    private func metricRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    private func formatSleep(_ minutes: Int?) -> String {
        guard let minutes else { return "无数据" }
        let hours = minutes / 60
        let mins = minutes % 60
        if mins == 0 { return "\(hours) 小时" }
        return "\(hours) 小时 \(mins) 分"
    }

    private func formatRHR(_ bpm: Double?) -> String {
        guard let bpm else { return "无数据" }
        return String(format: "%.0f bpm", bpm)
    }
}

#Preview("未授权") {
    NavigationStack {
        TodayView(isGloballyEnabled: true, healthSession: HealthSession())
    }
}
