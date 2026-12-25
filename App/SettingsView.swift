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
                Text("隐藏后，用 Spotlight 或在「应用程序」里再次打开 MacWidgets，就能回到这个窗口。")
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
