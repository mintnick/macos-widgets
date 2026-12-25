import AppIntents

/// The options under "编辑小组件".
struct WorldClockIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "世界时钟"
    static let description = IntentDescription("选择要显示的四个城市。")

    @Parameter(title: "时钟 1", default: .local) var first: City
    @Parameter(title: "时钟 2", default: .beijing) var second: City
    @Parameter(title: "时钟 3", default: .london) var third: City
    @Parameter(title: "时钟 4", default: .newYork) var fourth: City

    var cities: [City] { [first, second, third, fourth] }
}

extension City: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "城市"

    // App Intents reads these at build time, so they have to be literals.
    static let caseDisplayRepresentations: [City: DisplayRepresentation] = [
        .local: "本地",
        .auckland: "奥克兰",
        .sydney: "悉尼",
        .brisbane: "布里斯班",
        .perth: "珀斯",
        .tokyo: "东京",
        .seoul: "首尔",
        .beijing: "北京",
        .hongKong: "香港",
        .taipei: "台北",
        .singapore: "新加坡",
        .bangkok: "曼谷",
        .jakarta: "雅加达",
        .delhi: "新德里",
        .dubai: "迪拜",
        .moscow: "莫斯科",
        .istanbul: "伊斯坦布尔",
        .cairo: "开罗",
        .johannesburg: "约翰内斯堡",
        .athens: "雅典",
        .berlin: "柏林",
        .paris: "巴黎",
        .rome: "罗马",
        .madrid: "马德里",
        .amsterdam: "阿姆斯特丹",
        .zurich: "苏黎世",
        .stockholm: "斯德哥尔摩",
        .london: "伦敦",
        .lisbon: "里斯本",
        .utc: "UTC",
        .saoPaulo: "圣保罗",
        .newYork: "纽约",
        .toronto: "多伦多",
        .chicago: "芝加哥",
        .mexicoCity: "墨西哥城",
        .denver: "丹佛",
        .losAngeles: "洛杉矶",
        .vancouver: "温哥华",
        .honolulu: "檀香山",
    ]

    var name: LocalizedStringResource {
        Self.caseDisplayRepresentations[self]?.title ?? "\(rawValue)"
    }
}
