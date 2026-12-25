import AppIntents

/// The options under "编辑小组件".
///
/// Cities are plain text, not an `AppEnum`: decoding an enum goes through a system service that
/// turns away apps signed without a developer team, and every choice silently becomes its default.
struct WorldClockIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "世界时钟"
    static let description = IntentDescription("选择要显示的四个城市。")

    @Parameter(title: "时钟 1", default: "本地", optionsProvider: CityOptions()) var first: String
    @Parameter(title: "时钟 2", default: "北京", optionsProvider: CityOptions()) var second: String
    @Parameter(title: "时钟 3", default: "伦敦", optionsProvider: CityOptions()) var third: String
    @Parameter(title: "时钟 4", default: "纽约", optionsProvider: CityOptions()) var fourth: String

    var cities: [City] {
        [first, second, third, fourth].map { City(configured: $0) ?? .local }
    }
}

struct CityOptions: DynamicOptionsProvider {
    func results() async throws -> [String] {
        City.allCases.map(\.name)
    }
}
