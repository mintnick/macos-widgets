import SwiftUI

struct WorldClockSettings: View {
    var body: some View {
        Section {
            LabeledContent {} label: {
                Text("选择城市")
                Text("右键点桌面上的世界时钟，选「编辑“世界时钟”」。每个组件可以分别选四个城市。")
            }
        }
        DesktopWidgetSection(kind: SettingsPage.worldClock.widgetKind!)
    }
}
