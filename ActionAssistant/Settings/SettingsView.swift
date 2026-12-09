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
                if let notificationMessage {
                    Text(notificationMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("通知")
            } footer: {
                Text("Q11 临时默认：alert+sound，无 badge/critical。点通知或深链打开 ConfirmView；通知扩展内不跑 Shortcuts。")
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
            } header: {
                Text("半自动路径")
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
                Text("静音窗内尊重 quietHoursRespect（T8 落地）。当前仅为可持久化占位。")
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

    private func fireTestNotification() async {
        await refreshNotificationStatus()
        do {
            if NotificationService.shared.authorizationStatus == .notDetermined {
                _ = try await NotificationService.shared.requestAuthorization()
                await refreshNotificationStatus()
            }

            let hit = RuleHit(
                ruleId: "debug.test_notification",
                title: "九夏测试通知",
                reasonSummary: "这是一条测试通知。点击应打开确认页。深链：\(DeepLink.scheme)://hit/{id}",
                contextSnapshot: .empty,
                suggestedActions: [
                    ActionSpec(kind: "confirmInApp", confirmTitle: "测试确认", confirmDetail: "可执行建议 / 稍后 / 忽略"),
                ]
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
