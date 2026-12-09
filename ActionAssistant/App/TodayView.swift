import SwiftUI

struct TodayView: View {
    let isGloballyEnabled: Bool

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日摘要")
                        .font(.headline)
                    Text("HealthKit 授权与睡眠/恢复读数将在 T2 接入。模拟器无健康数据时会显示空态。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("状态") {
                LabeledContent("规则与提醒") {
                    Text(isGloballyEnabled ? "已启用" : "已暂停")
                        .foregroundStyle(isGloballyEnabled ? .primary : .secondary)
                }
                LabeledContent("健康数据") {
                    Text("尚未连接")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("今日")
    }
}

#Preview {
    NavigationStack {
        TodayView(isGloballyEnabled: true)
    }
}
