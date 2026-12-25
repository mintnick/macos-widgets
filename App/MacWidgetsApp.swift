import SwiftUI

/// One app hosts every tool. To add one: keep its state in `AppDelegate`, add its scene
/// here, and add its switch to `SettingsView`.
@main
struct MacWidgetsApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        ClaudeUsageMenu(store: delegate.claudeUsage, showSettings: delegate.showSettings)
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("设置…", action: delegate.showSettings).keyboardShortcut(",")
                }
            }
    }
}
