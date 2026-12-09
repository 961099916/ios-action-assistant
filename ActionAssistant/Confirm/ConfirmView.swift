import SwiftUI

struct ConfirmView: View {
    let hitID: UUID
    var hitStore: RuleHitStore
    var defaultShortcutName: String
    var onResolved: ((UserResolution) -> Void)?

    @State private var hit: PersistedRuleHit?
    @State private var statusMessage: String?
    @State private var isLaunchingShortcut = false

    var body: some View {
        NavigationStack {
            Group {
                if let hit {
                    content(for: hit)
                } else {
                    ContentUnavailableView(
                        "未找到命中",
                        systemImage: "link.badge.plus",
                        description: Text("本地没有 id=\(hitID.uuidString) 的记录。可先在设置里发测试通知。")
                    )
                }
            }
            .navigationTitle("确认")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { reload() }
        }
    }

    @ViewBuilder
    private func content(for hit: PersistedRuleHit) -> some View {
        let shortcutName = ShortcutsBridge.resolvedShortcutName(
            actions: hit.confirmableActions,
            defaultName: defaultShortcutName
        )

        List {
            Section {
                Text(hit.title)
                    .font(.title3.weight(.semibold))
                Text(hit.reasonSummary)
                    .foregroundStyle(.secondary)
                LabeledContent("状态") {
                    Text(hit.resolution.displayName)
                }
                LabeledContent("规则") {
                    Text(hit.ruleId)
                        .font(.caption.monospaced())
                }
            } header: {
                Text("命中详情")
            }

            if !hit.confirmableActions.isEmpty {
                Section("建议动作") {
                    ForEach(Array(hit.confirmableActions.enumerated()), id: \.offset) { _, action in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(action.confirmTitle ?? action.kind)
                                .font(.body.weight(.medium))
                            if let detail = action.confirmDetail {
                                Text(detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if action.kind == "runShortcut" {
                                Text("执行时将前台拉起同名快捷指令（须你事先自建；无后台静默）。")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    Task { await executeSuggested(hit: hit, shortcutName: shortcutName) }
                } label: {
                    if isLaunchingShortcut {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text(shortcutName == nil ? "执行建议" : "执行建议（拉起 Shortcuts）")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    isLaunchingShortcut
                        || hit.resolution == .confirmed
                        || hit.resolution == .shortcutLaunched
                )

                Button {
                    resolve(.snoozed, cancelNotification: false, status: "已标记为稍后。完整重新调度在 T8。")
                } label: {
                    Text("稍后提醒")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(hit.resolution == .snoozed)

                Button(role: .destructive) {
                    resolve(.dismissed, cancelNotification: true, status: "已忽略该命中。")
                } label: {
                    Text("忽略")
                        .frame(maxWidth: .infinity)
                }
                .disabled(hit.resolution == .dismissed)
            } footer: {
                Text("无地图/支付（Q9）。Shortcuts 仅前台 openURL；须在「快捷指令」App 自建同名指令，App 不会私有安装。")
            }

            if let statusMessage {
                Section {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func reload() {
        hit = hitStore.hit(id: hitID)
    }

    private func executeSuggested(hit: PersistedRuleHit, shortcutName: String?) async {
        if let shortcutName {
            isLaunchingShortcut = true
            defer { isLaunchingShortcut = false }
            do {
                try await ShortcutsBridge.run(
                    name: shortcutName,
                    input: hit.reasonSummary
                )
                resolve(
                    .shortcutLaunched,
                    cancelNotification: true,
                    status: "已前台拉起快捷指令「\(shortcutName)」。若未出现，请确认已自建同名指令。"
                )
            } catch {
                // Still mark confirmed so the hit is resolved; surface the launch error.
                resolve(
                    .confirmed,
                    cancelNotification: true,
                    status: "已标记已确认；Shortcuts 未拉起：\(error.localizedDescription)"
                )
            }
            return
        }

        resolve(
            .confirmed,
            cancelNotification: true,
            status: "已标记为已确认。未配置快捷指令名，故未拉起 Shortcuts（可在设置填写默认名）。"
        )
    }

    private func resolve(_ resolution: UserResolution, cancelNotification: Bool, status: String) {
        let updated = hitStore.applyResolution(id: hitID, resolution: resolution)
        hit = updated ?? hit
        if cancelNotification {
            NotificationService.shared.cancelNotification(hitId: hitID)
        }
        statusMessage = status
        if let updated {
            onResolved?(updated.resolution)
        }
    }
}

#Preview {
    let store = RuleHitStore()
    let hit = RuleHit(
        ruleId: "sleep.short_night",
        title: "睡眠偏短",
        reasonSummary: "昨晚约 360 分钟睡眠，低于你的阈值。",
        contextSnapshot: .empty,
        suggestedActions: [
            ActionSpec(kind: "confirmInApp", confirmTitle: "调整今晚安排", confirmDetail: "减少晚间高强度"),
            ActionSpec(kind: "runShortcut", shortcutName: "恢复夜"),
        ]
    )
    store.upsert(hit)
    return ConfirmView(hitID: hit.id, hitStore: store, defaultShortcutName: "恢复夜")
}
