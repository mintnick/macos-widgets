import SwiftUI

/// One app hosts every tool. To add a menu bar tool: keep its state in `AppDelegate`, add its
/// scene here, add its switch to `GeneralSettings`, and give it a `SettingsPage`.
@main
struct MacWidgetsApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        TranslateMenu(store: delegate.translate, showSettings: { delegate.showSettings(.translate) })
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("设置…") { delegate.showSettings() }.keyboardShortcut(",")
                }
            }
    }
}
