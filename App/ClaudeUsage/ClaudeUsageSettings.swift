import SwiftUI

struct ClaudeUsageSettings: View {
    @Bindable var store: UsageStore

    var body: some View {
        Section("Claude 用量") {
            Picker("显示内容", selection: $store.display) {
                ForEach(UsageDisplay.allCases, id: \.self) { Text($0.label) }
            }
            Picker("刷新间隔", selection: $store.refreshMinutes) {
                ForEach(UsageStore.refreshChoices, id: \.self) { Text("\($0) 分钟") }
            }
        }
        .disabled(!store.isShown)
    }
}

private extension UsageDisplay {
    var label: String {
        switch self {
        case .both: "5 小时和每周"
        case .fiveHour: "仅 5 小时"
        case .weekly: "仅每周"
        }
    }
}
