import SwiftUI

/// Shown at the bottom of each tool's menu bar panel.
struct PanelFooter: View {
    let showSettings: () -> Void

    var body: some View {
        Divider()
        HStack {
            Button("设置…", action: showSettings)
            Spacer()
            Button("退出 MacWidgets") { NSApplication.shared.terminate(nil) }
        }
    }
}
