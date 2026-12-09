import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Bindable var store: AppSettingsStore
    @Bindable var healthSession: HealthSession
    var hitStore: RuleHitStore
    @Bindable var navigationStore: AppNavigationStore

    @State private var notificationStatusText = "未知"
    @State private var notificationMessage: String?

    var body: some View {
        Form {
            Section {
                Toggle("启用规则与提醒", isOn: binding(\.isGloballyEnabled))
            } footer: {
                Text("关闭后将暂停规则评估与提醒。")
            }

            Section {
                LabeledContent("健康数据") {
                    Text(healthSession.state.statusLabel)
                        .foregroundStyle(.secondary)
                }
                Button {
                    Task { await healthSession.requestAuthorizationAndRefresh() }
                } label: {
                    Text(healthSession.hasRequestedAuthorization ? "重新请求 HealthKit 授权" : "授权 HealthKit 读取")
                }
                .disabled(healthSession.isRequesting || {
                    if case .unavailable = healthSession.state { return true }
                    return false
                }())
            } header: {
                Text("HealthKit")
            } footer: {
                Text("只读；不写回健康数据（Q5 临时默认）。")
            }

            Section {
                LabeledContent("通知权限") {
                    Text(notificationStatusText)
                        .foregroundStyle(.secondary)
                }
                Button("请求通知权限") {
                    Task {
                        do {
                            let granted = try await NotificationService.shared.requestAuthorization()
                            await refreshNotificationStatus()
                            notificationMessage = granted ? "已授权通知。" : "用户未授权通知。"
                        } catch {
                            notificationMessage = error.localizedDescription
                        }
                    }
                }
                Button("打开系统设置") {
                    NotificationService.shared.openSystemSettings()
                }
                Button("发送测试通知（约 1 秒后）") {
                    Task { await fireTestNotification() }
                }
                Button("打开最近命中确认页") {
                    guard let latest = hitStore.hits.first else {
                        notificationMessage = "尚无命中记录，请先发送测试通知。"
                        return
                    }
                    navigationStore.openHit(id: latest.id, store: hitStore)
                }
                .disabled(hitStore.hits.isEmpty)
                Button("评估规则（fixture，尊重冷却/静音）") {
                    Task { await runPlannerWithFixture() }
                }
                if let notificationMessage {
                    Text(notificationMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("通知")
            } footer: {
                Text("Q11：alert+sound。测试通知绕过冷却便于调试；「评估规则」走 ActionPlanner。点通知按 payload 路径（确认页 / Shortcuts）执行；扩展内不跑 Shortcuts。")
            }

            Section {
                Picker("默认路径", selection: binding(\.semiAutoPath)) {
                    ForEach(SemiAutoPath.allCases) { path in
                        Text(path.displayName).tag(path)
                    }
                }

                TextField("默认快捷指令名", text: binding(\.defaultShortcutName))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                Button("试跑默认快捷指令（前台）") {
                    Task { await tryRunDefaultShortcut() }
                }
                .disabled(store.settings.defaultShortcutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } header: {
                Text("半自动路径")
            } footer: {
                Text("US-04：切换路径后，下一条通知的 payload 会带上该路径；点击后走确认页或前台 Shortcuts。须自建同名快捷指令；禁止后台静默调用。")
            }

            Section {
                Toggle("启用静音时段", isOn: quietHoursBinding(\.enabled))

                DatePicker(
                    "开始",
                    selection: quietHoursTimeBinding(\.startMinutes),
                    displayedComponents: .hourAndMinute
                )
                .disabled(!store.settings.quietHours.enabled)

                DatePicker(
                    "结束",
                    selection: quietHoursTimeBinding(\.endMinutes),
                    displayedComponents: .hourAndMinute
                )
                .disabled(!store.settings.quietHours.enabled)
            } header: {
                Text("静音时段")
            } footer: {
                Text("启用后，quietHoursRespect=true 的规则在窗内会被 ActionPlanner 跳过（可在下方调试区看到原因）。")
            }

            if !navigationStore.lastPlanSkips.isEmpty || navigationStore.lastPlanScheduledCount > 0 {
                Section {
                    LabeledContent("最近调度") {
                        Text("\(navigationStore.lastPlanScheduledCount) 条")
                    }
                    ForEach(navigationStore.lastPlanSkips) { skip in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(skip.ruleId) · \(skip.reason.rawValue)")
                                .font(.caption.monospaced())
                            Text(skip.detail)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("ActionPlanner 调试")
                } footer: {
                    Text("冷却期内同 ruleId 不重复调度；静音跳过原因可见。")
                }
            }

            Section {
                Stepper(
                    value: binding(\.targetSleepMinutes),
                    in: 4 * 60 ... 12 * 60,
                    step: 15
                ) {
                    Text("目标睡眠 \(formattedDuration(store.settings.targetSleepMinutes))")
                }
                Stepper(
                    value: binding(\.shortSleepThresholdMinutes),
                    in: 3 * 60 ... 10 * 60,
                    step: 15
                ) {
                    Text("偏短阈值 \(formattedDuration(store.settings.shortSleepThresholdMinutes))")
                }
                Stepper(
                    value: Binding(
                        get: { Int(store.settings.rhrAlertThresholdBPM.rounded()) },
                        set: { newValue in
                            store.update { $0.rhrAlertThresholdBPM = Double(newValue) }
                        }
                    ),
                    in: 45 ... 90,
                    step: 1
                ) {
                    Text("静息心率提醒阈值 \(Int(store.settings.rhrAlertThresholdBPM.rounded())) bpm")
                }
            } header: {
                Text("规则阈值")
            } footer: {
                Text("Q4 临时默认（规格建议值），可配置。")
            }

            if let message = store.lastErrorMessage {
                Section {
                    Text(message)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }
        }
        .navigationTitle("设置")
        .task {
            await refreshNotificationStatus()
        }
    }

    private func refreshNotificationStatus() async {
        await NotificationService.shared.refreshAuthorizationStatus()
        switch NotificationService.shared.authorizationStatus {
        case .authorized: notificationStatusText = "已授权"
        case .provisional: notificationStatusText = "临时授权"
        case .denied: notificationStatusText = "已拒绝"
        case .notDetermined: notificationStatusText = "未请求"
        case .ephemeral: notificationStatusText = "临时"
        @unknown default: notificationStatusText = "未知"
        }
    }

    private func tryRunDefaultShortcut() async {
        let name = store.settings.defaultShortcutName.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await ShortcutsBridge.run(name: name, input: "九夏试跑")
            notificationMessage = "已请求打开快捷指令「\(name)」。若未跳转，请确认已自建同名指令。"
        } catch {
            notificationMessage = error.localizedDescription
        }
    }

    /// Short-sleep fixture through ActionPlanner (cooldown + quiet respected).
    private func runPlannerWithFixture() async {
        var context = HealthContext.empty
        context.asOf = Date()
        context.sleepMinutesLastNight = 360
        context.restingHeartRate = 72

        let rules = RuleCatalog.loadBuiltInOrEmpty()
        let result = ActionPlanner.plan(
            rules: rules,
            context: context,
            settings: store.settings,
            recentHits: hitStore.hits
        )
        navigationStore.recordPlan(result)

        guard !result.scheduled.isEmpty else {
            let reasons = result.skipped
                .filter { $0.reason == .cooldown || $0.reason == .quietHours || $0.reason == .globallyDisabled }
                .map { "\($0.ruleId):\($0.reason.rawValue)" }
                .joined(separator: ", ")
            notificationMessage = reasons.isEmpty
                ? "未调度：条件未命中或无启用规则。"
                : "未调度（冷却/静音/全局）：\(reasons)"
            return
        }

        await refreshNotificationStatus()
        do {
            if NotificationService.shared.authorizationStatus == .notDetermined {
                _ = try await NotificationService.shared.requestAuthorization()
                await refreshNotificationStatus()
            }
            for hit in result.scheduled {
                hitStore.upsert(hit)
                try await NotificationService.shared.scheduleRuleHitNotification(
                    hit: hit,
                    executionPath: result.executionPath,
                    delaySeconds: 1
                )
            }
            notificationMessage =
                "已按路径 \(result.executionPath.displayName) 调度 \(result.scheduled.count) 条；跳过 \(result.skipped.count) 条。"
            navigationStore.bannerMessage = notificationMessage
        } catch {
            notificationMessage = error.localizedDescription
        }
    }

    private func fireTestNotification() async {
        await refreshNotificationStatus()
        do {
            if NotificationService.shared.authorizationStatus == .notDetermined {
                _ = try await NotificationService.shared.requestAuthorization()
                await refreshNotificationStatus()
            }

            var actions: [ActionSpec] = [
                ActionSpec(kind: "confirmInApp", confirmTitle: "测试确认", confirmDetail: "可执行建议 / 稍后 / 忽略"),
            ]
            let shortcut = store.settings.defaultShortcutName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !shortcut.isEmpty {
                actions.append(ActionSpec(kind: "runShortcut", shortcutName: shortcut))
            }
            let hit = RuleHit(
                ruleId: "debug.test_notification",
                title: "九夏测试通知",
                reasonSummary: "这是一条测试通知。点击应打开确认页。深链：\(DeepLink.scheme)://hit/{id}",
                contextSnapshot: .empty,
                suggestedActions: actions
            )
            hitStore.upsert(hit)
            try await NotificationService.shared.scheduleRuleHitNotification(
                hit: hit,
                executionPath: store.settings.semiAutoPath,
                delaySeconds: 1
            )
            notificationMessage = "已调度测试通知。hit id=\(hit.id.uuidString)"
            navigationStore.bannerMessage = "已保存测试命中，等待通知点击或手动打开 \(DeepLink.url(forHitId: hit.id).absoluteString)"
        } catch {
            notificationMessage = error.localizedDescription
        }
    }

    private func binding<V>(_ keyPath: WritableKeyPath<AppSettings, V>) -> Binding<V> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { newValue in
                store.update { $0[keyPath: keyPath] = newValue }
            }
        )
    }

    private func quietHoursBinding<V>(_ keyPath: WritableKeyPath<QuietHours, V>) -> Binding<V> {
        Binding(
            get: { store.settings.quietHours[keyPath: keyPath] },
            set: { newValue in
                store.update { $0.quietHours[keyPath: keyPath] = newValue }
            }
        )
    }

    private func quietHoursTimeBinding(_ keyPath: WritableKeyPath<QuietHours, Int>) -> Binding<Date> {
        Binding(
            get: {
                minutesToDate(store.settings.quietHours[keyPath: keyPath])
            },
            set: { date in
                store.update { $0.quietHours[keyPath: keyPath] = dateToMinutes(date) }
            }
        )
    }

    private func minutesToDate(_ minutes: Int) -> Date {
        Calendar.current.date(
            bySettingHour: minutes / 60,
            minute: minutes % 60,
            second: 0,
            of: Date()
        ) ?? Date()
    }

    private func dateToMinutes(_ date: Date) -> Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }

    private func formattedDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if mins == 0 { return "\(hours) 小时" }
        return "\(hours) 小时 \(mins) 分"
    }
}

#Preview {
    NavigationStack {
        SettingsView(
            store: AppSettingsStore(),
            healthSession: HealthSession(),
            hitStore: RuleHitStore(),
            navigationStore: AppNavigationStore()
        )
    }
}
