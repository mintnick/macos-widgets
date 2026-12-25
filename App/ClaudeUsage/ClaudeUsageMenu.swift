import SwiftUI

struct ClaudeUsageMenu: Scene {
    @Bindable var store: UsageStore
    let showSettings: () -> Void

    var body: some Scene {
        // Without `isInserted`, removing the item would quit the whole app.
        MenuBarExtra(isInserted: $store.isShown) {
            UsagePanel(store: store, showSettings: showSettings)
        } label: {
            Text(store.menuBarTitle).monospacedDigit()
        }
        .menuBarExtraStyle(.window)
    }
}
