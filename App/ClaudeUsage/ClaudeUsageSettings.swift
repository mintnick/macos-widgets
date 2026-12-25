import SwiftUI

struct ClaudeUsageSettings: View {
    @Bindable var store: UsageStore

    var body: some View {
        Section {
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
        } footer: {
            Text("由 MacWidgets 在后台查询，不消耗 token。app 没有运行时不会更新。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        DesktopWidgetSection(kind: UsageReport.widgetKind)
    }
}
