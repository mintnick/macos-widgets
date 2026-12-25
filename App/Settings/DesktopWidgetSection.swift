import SwiftUI
import WidgetKit

/// Shows whether a desktop widget is in use, and reloads it.
struct DesktopWidgetSection: View {
    let kind: String
    /// Nil until known, or when the system won't say.
    @State private var count: Int?

    var body: some View {
        Section("桌面小组件") {
            LabeledContent {
                Button("重新加载") { WidgetCenter.shared.reloadTimelines(ofKind: kind) }
            } label: {
                if let count, count > 0 {
                    Text("已添加 \(count) 个")
                } else {
                    Text(count == nil ? "添加到桌面" : "还没有添加")
                }
                Text("在桌面空白处右键，选「编辑小组件」，搜索 MacWidgets 即可添加。")
            }
        }
        .task { await update() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await update() }
        }
    }

    private func update() async {
        count = try? await WidgetCenter.shared.currentConfigurations().count { $0.kind == kind }
    }
}
