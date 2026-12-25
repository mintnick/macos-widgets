import SwiftUI

struct SettingsView: View {
    @Bindable var claudeUsage: UsageStore
    @Bindable var translate: TranslateStore

    var body: some View {
        Form {
            Section("菜单栏项目") {
                Toggle("Claude 用量", isOn: $claudeUsage.isShown)
                Toggle("翻译", isOn: $translate.isShown)
            }

            ClaudeUsageSettings(store: claudeUsage)
            TranslateSettings(store: translate)

            Section("通用") {
                LaunchAtLoginToggle()
                LabeledContent("MacWidgets 正在后台运行") {
                    Button("退出") { NSApplication.shared.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}
