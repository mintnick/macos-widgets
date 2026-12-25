import AppKit
import SwiftUI

/// The content of the settings window: a toolbar with one tab per page.
final class SettingsTabs: NSTabViewController {
    init(content: (SettingsPage) -> AnyView) {
        super.init(nibName: nil, bundle: nil)
        tabStyle = .toolbar
        for page in SettingsPage.allCases {
            let form = Form { content(page) }
                .formStyle(.grouped)
                .frame(width: 480)
                .fixedSize(horizontal: false, vertical: true)
            let host = NSHostingController(rootView: form)
            host.sizingOptions = .preferredContentSize
            host.title = page.title

            let item = NSTabViewItem(viewController: host)
            item.label = page.title
            item.image = NSImage(systemSymbolName: page.symbol, accessibilityDescription: nil)
            addTabViewItem(item)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func select(_ page: SettingsPage) {
        selectedTabViewItemIndex = SettingsPage.allCases.firstIndex(of: page)!
    }
}
