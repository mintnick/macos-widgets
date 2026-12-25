import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            Section("通用") {
                LaunchAtLoginToggle()
                LabeledContent("MacWidgets 正在后台运行") {
                    Button("退出") { NSApplication.shared.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
