import AppKit
import SwiftUI
import WidgetKit

/// Owns the settings window and the state of the tools.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let claudeUsage = UsageStore()
    let translate = TranslateStore()
    private var settingsWindow: NSWindow?
    private var settingsTabs: SettingsTabs?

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

    /// Clicking a desktop widget arrives here, naming the widget; show its page.
    func application(
        _ application: NSApplication, continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void
    ) -> Bool {
        let kind = userActivity.userInfo?[WidgetCenter.UserInfoKey.kind] as? String
        showSettings(SettingsPage(widgetKind: kind ?? userActivity.activityType))
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// Without a page, a new window starts on the first one and an open window stays where it is.
    ///
    /// While the settings are open the app has a Dock icon and is in the ⌘Tab switcher.
    func showSettings(_ page: SettingsPage? = nil) {
        let isOpen = settingsWindow.map { $0.isVisible || $0.isMiniaturized } ?? false
        if !isOpen {
            let tabs = SettingsTabs(content: settings)
            let window = NSWindow(contentViewController: tabs)
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.toolbarStyle = .preference
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsTabs = tabs
            settingsWindow = window
        }
        if let page { settingsTabs?.select(page) }
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
        settingsWindow?.deminiaturize(nil)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func settings(for page: SettingsPage) -> AnyView {
        switch page {
        case .general: AnyView(GeneralSettings(translate: translate))
        case .translate: AnyView(TranslateSettings(store: translate))
        case .worldClock: AnyView(WorldClockSettings())
        case .usMarket: AnyView(USMarketSettings())
        case .claudeUsage: AnyView(ClaudeUsageSettings(store: claudeUsage))
        }
    }

    func windowWillClose(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}
