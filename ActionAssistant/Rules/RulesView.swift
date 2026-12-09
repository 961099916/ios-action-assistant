import SwiftUI

struct RulesView: View {
    @Bindable var settingsStore: AppSettingsStore
    private let rules: [RuleDefinition]

    init(settingsStore: AppSettingsStore, rules: [RuleDefinition]? = nil) {
        self.settingsStore = settingsStore
        self.rules = rules ?? RuleCatalog.loadBuiltInOrEmpty()
    }

    var body: some View {
        List {
            Section {
                ForEach(rules) { rule in
                    Toggle(isOn: binding(for: rule)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(rule.title)
                                .font(.body.weight(.medium))
                            if let body = rule.bodyTemplate {
                                Text(body)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            Text(rule.id)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            } footer: {
                Text("规则仅本地 Bundle JSON，无远程下发。命中后的通知在 T5；阈值见设置（Q4 临时默认）。")
            }

            if rules.isEmpty {
                Section {
                    Text("未加载到内置规则文件。")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("规则")
    }

    private func binding(for rule: RuleDefinition) -> Binding<Bool> {
        Binding(
            get: {
                rule.isEffectivelyEnabled(overrides: settingsStore.settings.ruleEnabledOverrides)
            },
            set: { enabled in
                settingsStore.update { settings in
                    settings.ruleEnabledOverrides[rule.id] = enabled
                }
            }
        )
    }
}

#Preview {
    NavigationStack {
        RulesView(settingsStore: AppSettingsStore())
    }
}
