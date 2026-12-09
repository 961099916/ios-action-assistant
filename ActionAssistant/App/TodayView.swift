import SwiftUI

struct TodayView: View {
    let isGloballyEnabled: Bool
    let settings: AppSettings
    @Bindable var healthSession: HealthSession

    @State private var showFixturePreview = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日摘要")
                        .font(.headline)
                    summaryBody
                }
                .padding(.vertical, 4)
            } footer: {
                Text("只读 HealthKit 聚合；缺字段就标明「无数据」，不编造睡眠/HRV/恢复分。")
            }

            if case .ready(let context) = healthSession.state {
                metricsSections(context)
                ruleBasisSection(context)
            } else if showFixturePreview {
                let fixture = ContextBuilder.build(from: HealthContextFixture.overnightWithHRV())
                metricsSections(fixture)
                ruleBasisSection(fixture)
                Section {
                    Text("以上为本地 fixture 预览，不是本机 HealthKit 读数。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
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
                if case .unavailable = healthSession.state {
                    Button(showFixturePreview ? "隐藏 fixture 预览" : "预览 fixture 摘要（非真机数据）") {
                        showFixturePreview.toggle()
                    }
                }
            } header: {
                Text("HealthKit")
            } footer: {
                Text("用途：根据睡眠与恢复相关指标本地提醒你（§9）。P0 无信用卡、无 openGym 文案。")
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
            Text("当前环境无 HealthKit。模拟器通常无法提供真实睡眠/心率；可用下方 fixture 预览版式，真机授权后看真实摘要。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .needsAuthorization:
            Text("尚未请求健康数据授权。授权后显示昨夜睡眠与恢复相关摘要；未授权前不会假装已有数据。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .loading:
            HStack(spacing: 8) {
                ProgressView()
                Text("正在读取并聚合健康数据…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        case .ready:
            Text("以下为今日可用指标。单项缺失会单独标明。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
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
    private func metricsSections(_ context: HealthContext) -> some View {
        Section("睡眠") {
            metricRow("昨夜睡眠", value: TodaySummaryCopy.sleepValue(context.sleepMinutesLastNight))
            if let note = TodaySummaryCopy.sleepNote(context.sleepMinutesLastNight) {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let stages = TodaySummaryCopy.stageSummary(context) {
                metricRow("分期", value: stages)
            } else if context.sleepMinutesLastNight != nil {
                Text("有总睡眠，但无分期明细。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }

        Section("恢复相关") {
            metricRow("静息心率", value: TodaySummaryCopy.rhrValue(context.restingHeartRate))
            if let note = TodaySummaryCopy.rhrNote(context.restingHeartRate) {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            metricRow("HRV SDNN", value: TodaySummaryCopy.hrvValue(context.hrvSDNN))
            if let note = TodaySummaryCopy.hrvNote(context.hrvSDNN) {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func ruleBasisSection(_ context: HealthContext) -> some View {
        Section {
            ForEach(TodaySummaryCopy.ruleBasisHints(context: context, settings: settings), id: \.self) { line in
                Text(line)
                    .font(.footnote)
            }
        } header: {
            Text("规则依据")
        } footer: {
            Text("阈值可在「设置」调整。冷却/静音跳过原因见设置里 ActionPlanner 调试。")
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
}

#Preview("Fixture 摘要") {
    NavigationStack {
        TodayView(
            isGloballyEnabled: true,
            settings: .default,
            healthSession: HealthSession()
        )
    }
}
