import SwiftUI

struct ConfirmView: View {
    let hitID: UUID
    var hitStore: RuleHitStore
    var onResolved: ((UserResolution) -> Void)?

    @State private var hit: PersistedRuleHit?
    @State private var statusMessage: String?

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
                                Text("Shortcuts 拉起将在 T7 接入；现在「执行」仅标记已确认。")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }

            Section {
                Button {
                    resolve(.confirmed, cancelNotification: true)
                } label: {
                    Text("执行建议")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(hit.resolution == .confirmed)

                Button {
                    resolve(.snoozed, cancelNotification: false)
                } label: {
                    Text("稍后提醒")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(hit.resolution == .snoozed)

                Button(role: .destructive) {
                    resolve(.dismissed, cancelNotification: true)
                } label: {
                    Text("忽略")
                        .frame(maxWidth: .infinity)
                }
                .disabled(hit.resolution == .dismissed)
            } footer: {
                Text("无地图/支付动作（Q9）。重复打开同一命中保持已有决议；再次点同一按钮为幂等。")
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

    private func resolve(_ resolution: UserResolution, cancelNotification: Bool) {
        let updated = hitStore.applyResolution(id: hitID, resolution: resolution)
        hit = updated ?? hit
        if cancelNotification {
            NotificationService.shared.cancelNotification(hitId: hitID)
        }
        switch resolution {
        case .confirmed:
            statusMessage = "已标记为已确认（未拉起 Shortcuts）。"
        case .snoozed:
            statusMessage = "已标记为稍后。完整重新调度在 T8。"
        case .dismissed:
            statusMessage = "已忽略该命中。"
        case .pending:
            statusMessage = nil
        }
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
        ]
    )
    store.upsert(hit)
    return ConfirmView(hitID: hit.id, hitStore: store)
}
