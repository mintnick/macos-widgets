import AppKit
import SwiftUI

/// Owns each tool's state and the settings window.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let claudeUsage = UsageStore()
    private var settingsWindow: NSWindow?

    /// Opening the app shows the settings; starting at login stays quiet.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let launchedAtLogin = event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
            == OSType(keyAELaunchedAsLogInItem)
        if !launchedAtLogin { showSettings() }
    }

    /// The app has no Dock icon, so opening it again (Spotlight, Finder) is how to get back to
    /// the settings when every menu bar item is hidden.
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
