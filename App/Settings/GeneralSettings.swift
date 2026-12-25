import SwiftUI

/// The main page: menu bar items and settings for the whole app.
struct GeneralSettings: View {
    @Bindable var translate: TranslateStore

    var body: some View {
        Section("菜单栏项目") {
            Toggle("翻译", isOn: $translate.isShown)
        }

        Section("全局") {
            LaunchAtLoginToggle()
            LabeledContent {
                Button("退出") { NSApplication.shared.terminate(nil) }
            } label: {
                Text("MacWidgets 正在后台运行")
                Text("退出后，菜单栏项目会消失，Claude 用量会停止更新，两个时钟不受影响。")
            }
        }
    }
}
