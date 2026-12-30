import SwiftUI

struct RideSettings: View {
    let locator: RideLocator

    var body: some View {
        Section {
            LabeledContent {
                Button("重新定位") { locator.locate() }
            } label: {
                Text("所在地：\(locator.place.map { $0.city ?? "当前位置" } ?? "未知")")
                if let message = locator.errorMessage {
                    Text(message).foregroundStyle(.red)
                } else {
                    Text("打开 app 和唤醒 Mac 时自动更新。")
                }
                Link("定位权限设置", destination: URL(
                    string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")!)
            }
            LabeledContent {} label: {
                Text("判断标准")
                Text("""
                    只看 \(RideLimits.ridingHours.lowerBound) 点到 \(RideLimits.ridingHours.upperBound) 点。\
                    预报有雨、降雨概率达到 \(Int(RideLimits.rainChance))%、风速达到 \(Int(RideLimits.wind)) km/h \
                    或阵风达到 \(Int(RideLimits.gust)) km/h，就提示不宜骑车。
                    """)
            }
            LabeledContent {
                Link("打开网页", destination: URL(string: "https://open-meteo.com/")!)
            } label: {
                Text("天气数据")
                Text("来自 Open-Meteo，大约每 8 小时更新一次。")
            }
        }
        DesktopWidgetSection(kind: SettingsPage.ride.widgetKind!)
    }
}
