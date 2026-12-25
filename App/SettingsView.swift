import SwiftUI

struct SettingsView: View {
    let claudeUsage: UsageStore
    @Bindable var translate: TranslateStore

    var body: some View {
        Form {
            Section("菜单栏项目") {
                Toggle("翻译", isOn: $translate.isShown)
            }

            TranslateSettings(store: translate)
            ClaudeUsageSettings(store: claudeUsage)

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
