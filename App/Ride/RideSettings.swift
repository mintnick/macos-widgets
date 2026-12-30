import SwiftUI

struct RideSettings: View {
    var body: some View {
        Section {
            LabeledContent {} label: {
                Text("选择城市")
                Text("右键点桌面上的骑行天气，选「编辑“骑行天气”」，输入城市名。")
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
