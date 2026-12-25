import SwiftUI

struct USMarketSettings: View {
    var body: some View {
        Section {
            LabeledContent {
                Link("打开网页", destination: NYSECalendarPage.url)
            } label: {
                Text("假期和提前收盘")
                Text("每 12 小时从 NYSE 日历读取一次，读取失败时用上次的结果。")
            }
        }
        DesktopWidgetSection(kind: SettingsPage.usMarket.widgetKind!)
    }
}
