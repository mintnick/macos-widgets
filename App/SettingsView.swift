import SwiftUI

struct SettingsView: View {
    @Bindable var claudeUsage: UsageStore

    var body: some View {
        Form {
            Section {
                Toggle("Claude 用量", isOn: $claudeUsage.isShown)
            } header: {
                Text("菜单栏项目")
            } footer: {
                Text("隐藏后，点 Dock 里的 MacWidgets 图标就能回到这个窗口。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ClaudeUsageSettings(store: claudeUsage)

            Section("通用") {
                LaunchAtLoginToggle()
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
