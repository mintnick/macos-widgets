import SwiftUI

/// One app hosts every tool. To add a menu bar tool: keep its state in `AppDelegate`, add its
/// scene here, and add its switch to `SettingsView`.
@main
struct MacWidgetsApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        // An app needs at least one scene. The real settings window belongs to `AppDelegate`,
        // which also shows it when the app is opened.
        Settings { EmptyView() }
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("设置…", action: delegate.showSettings).keyboardShortcut(",")
                }
            }
    }
}
