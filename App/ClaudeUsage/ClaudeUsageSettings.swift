import SwiftUI

struct ClaudeUsageSettings: View {
    @Bindable var store: UsageStore

    var body: some View {
        Section("Claude 用量") {
            Picker("自动刷新", selection: $store.refreshMinutes) {
                ForEach(UsageStore.refreshChoices, id: \.self) { Text("每 \($0) 分钟").tag($0) }
                Divider()
                Text("仅手动").tag(UsageStore.manualOnly)
            }
            LabeledContent {
                Button("立即刷新") { Task { await store.refresh() } }
                    .disabled(store.isRefreshing)
            } label: {
                if let updated = store.report?.updated {
                    Text("更新于 \(updated, format: .dateTime.month().day().hour().minute())")
                } else {
                    Text("尚未更新")
                }
                if let message = store.report?.errorMessage { Text(message).foregroundStyle(.red) }
            }
        }
    }
}
