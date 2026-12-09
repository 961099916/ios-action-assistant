import SwiftUI

/// Placeholder rule list until T4 RuleEngine + bundled JSON.
struct RulesPlaceholderView: View {
    private let placeholders: [(id: String, title: String, subtitle: String)] = [
        ("sleep.short_night", "睡眠不足", "昨夜睡眠低于目标时长时提醒"),
        ("recovery.elevated_rhr", "恢复偏低（占位）", "静息心率偏高时提醒（T4 落地）"),
    ]

    var body: some View {
        List {
            Section {
                ForEach(placeholders, id: \.id) { rule in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(rule.title)
                                .font(.body.weight(.medium))
                            Spacer()
                            Text("即将上线")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(rule.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(rule.id)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 2)
                }
            } footer: {
                Text("规则引擎与可开关列表在 T4 实现；此处仅为导航占位。")
            }
        }
        .navigationTitle("规则")
    }
}

#Preview {
    NavigationStack {
        RulesPlaceholderView()
    }
}
