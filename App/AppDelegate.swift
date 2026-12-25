import AppKit
import SwiftUI

/// Owns the settings window and the state of the menu bar tools.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let translate = TranslateStore()
    private var settingsWindow: NSWindow?

    /// Opening the app shows the settings; starting at login stays quiet.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let launchedAtLogin = event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
            == OSType(keyAELaunchedAsLogInItem)
        if !launchedAtLogin { showSettings() }
    }

    /// The app has no Dock icon, so opening it again (Spotlight, Finder) is how to get back to
    /// the settings.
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
                contentViewController: NSHostingController(rootView: SettingsView(translate: translate)))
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
