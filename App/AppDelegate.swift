import AppKit
import SwiftUI

/// Owns the settings window and the state of the tools.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let claudeUsage = UsageStore()
    let translate = TranslateStore()
    private var settingsWindow: NSWindow?

    /// Opening the app shows the settings; starting at login stays quiet.
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Delivered immediately: they are otherwise held back until the app is active.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(refreshClaudeUsage), name: UsageReport.refreshRequest, object: nil,
            suspensionBehavior: .deliverImmediately)

        let event = NSAppleEventManager.shared().currentAppleEvent
        let launchedAtLogin = event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
            == OSType(keyAELaunchedAsLogInItem)
        if !launchedAtLogin { showSettings() }
    }

    /// The refresh button on the desktop widget.
    @objc private func refreshClaudeUsage() {
        Task { await claudeUsage.refresh() }
    }

    /// The app usually has no Dock icon, so opening it again (Spotlight, Finder) is how to get back to
    /// the settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    /// Clicking a desktop widget arrives here, naming the widget.
    func application(
        _ application: NSApplication, continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void
    ) -> Bool {
        showSettings()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// While the settings are open the app has a Dock icon and is in the ⌘Tab switcher.
    func showSettings() {
        let isOpen = settingsWindow.map { $0.isVisible || $0.isMiniaturized } ?? false
        if !isOpen {
            let window = NSWindow(
                contentViewController: NSHostingController(rootView: SettingsView(claudeUsage: claudeUsage, translate: translate)))
            window.title = "MacWidgets 设置"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        settingsWindow?.deminiaturize(nil)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}
