import ServiceManagement
import SwiftUI

struct LaunchAtLoginToggle: View {
    @State private var isOn = SMAppService.mainApp.status == .enabled
    @State private var errorMessage: String?

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: update)) {
            Text("开机启动")
            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
        }
    }

    private func update(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            errorMessage = nil
        } catch {
            errorMessage = "设置失败：\(error.localizedDescription)"
        }
        isOn = SMAppService.mainApp.status == .enabled
    }
}
