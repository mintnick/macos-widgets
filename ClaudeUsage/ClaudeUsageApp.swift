import SwiftUI

@main
struct ClaudeUsageApp: App {
    @State private var store = UsageStore()

    var body: some Scene {
        MenuBarExtra {
            UsagePanel(store: store)
        } label: {
            let title = MenuBarTitle(snapshot: store.snapshot, isOutdated: store.errorMessage != nil)
            Image(nsImage: title.image).accessibilityLabel(title.text.string)
        }
        .menuBarExtraStyle(.window)
    }
}
