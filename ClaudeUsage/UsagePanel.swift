import ServiceManagement
import SwiftUI

struct UsagePanel: View {
    let store: UsageStore
    @State private var launchAtLogin = false
    @State private var loginItemError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            UsageRow(title: "5 小时", window: store.snapshot?.fiveHour)
            UsageRow(title: "每周", window: store.snapshot?.weekly)

            if let message = store.errorMessage ?? loginItemError {
                Text(message).font(.caption).foregroundStyle(.red)
            }

            Divider()

            Toggle("开机启动", isOn: Binding(get: { launchAtLogin }, set: setLaunchAtLogin))
                .toggleStyle(.checkbox)

            HStack {
                if let date = store.lastUpdated {
                    Text("更新于 \(date, format: .dateTime.hour().minute())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("刷新") { Task { await store.refresh() } }
                    .disabled(store.isRefreshing)
                Button("退出") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 260)
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            Task { await store.refreshIfStale() }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = "开机启动设置失败：\(error.localizedDescription)"
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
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
                Text(window.map { "\($0.percentUsed)%" } ?? "–%")
                    .monospacedDigit()
                    .bold()
                    .foregroundStyle(Color(nsColor: window?.level.color ?? .systemGray))
            }
            if let resets = window?.resets {
                Text("重置：\(resets)").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
