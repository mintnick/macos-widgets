import AppKit
import SwiftUI

/// Owns each tool's state and the settings window.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let claudeUsage = UsageStore()
    private var settingsWindow: NSWindow?

    /// With every item hidden there is nothing to click, so opening the app shows the settings.
    func applicationDidFinishLaunching(_ notification: Notification) {
        if !claudeUsage.isShown { showSettings() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func showSettings() {
        if settingsWindow?.isVisible != true {
            let window = NSWindow(
                contentViewController: NSHostingController(rootView: SettingsView(claudeUsage: claudeUsage)))
            window.title = "MacWidgets 设置"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApplication.shared.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
