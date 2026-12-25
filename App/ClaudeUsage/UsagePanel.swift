import SwiftUI

struct UsagePanel: View {
    let store: UsageStore
    let showSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Claude 用量").font(.headline)
            UsageRow(title: "5 小时", window: store.snapshot?.fiveHour)
            UsageRow(title: "每周", window: store.snapshot?.weekly)

            if let message = store.errorMessage {
                Text(message).font(.caption).foregroundStyle(.red)
            }

            HStack {
                if let date = store.lastUpdated {
                    Text("更新于 \(date, format: .dateTime.hour().minute())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("刷新") { Task { await store.refresh() } }
                    .disabled(store.isRefreshing)
            }

            PanelFooter(showSettings: showSettings)
        }
        .padding(14)
        .frame(width: 260)
        .onAppear { Task { await store.refreshIfStale() } }
    }
}

private struct UsageRow: View {
    let title: String
    let window: UsageSnapshot.Window?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(window.map { "\($0.percentUsed)%" } ?? "–%").monospacedDigit().bold()
            }
            if let resets = window?.resets {
                Text("重置：\(resets)").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
