import SwiftUI

struct TranslateMenu: Scene {
    @Bindable var store: TranslateStore
    let showSettings: () -> Void

    var body: some Scene {
        // Without `isInserted`, removing the item would quit the whole app.
        MenuBarExtra("翻译", systemImage: "translate", isInserted: $store.isShown) {
            TranslatePanel(store: store, showSettings: showSettings)
        }
        .menuBarExtraStyle(.window)
    }
}
