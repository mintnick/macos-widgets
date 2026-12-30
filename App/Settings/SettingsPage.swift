/// The tabs of the settings window, in order: one for the app, then one per tool.
enum SettingsPage: String, CaseIterable {
    case general, translate, worldClock, usMarket, ride, usage

    var title: String {
        switch self {
        case .general: "通用"
        case .translate: "翻译"
        case .worldClock: "世界时钟"
        case .usMarket: "美股时钟"
        case .ride: "骑行天气"
        case .usage: "AI 用量"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .translate: "translate"
        case .worldClock: "globe"
        case .usMarket: "chart.line.uptrend.xyaxis"
        case .ride: "bicycle"
        case .usage: "gauge.with.dots.needle.33percent"
        }
    }

    /// The `kind` of the page's desktop widget, as declared in `Widgets/`.
    var widgetKind: String? {
        switch self {
        case .general, .translate: nil
        case .worldClock: "WorldClock"
        case .usMarket: "USMarket"
        case .ride: "Ride"
        case .usage: UsageReport.widgetKind
        }
    }

    init?(widgetKind: String) {
        guard let page = Self.allCases.first(where: { $0.widgetKind == widgetKind }) else { return nil }
        self = page
    }
}
