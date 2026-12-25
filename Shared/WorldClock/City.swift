import Foundation

/// A clock's time zone. Names are saved in each widget's configuration, so don't change them.
enum City: String, CaseIterable, Sendable {
    case local
    case auckland = "Pacific/Auckland"
    case sydney = "Australia/Sydney"
    case brisbane = "Australia/Brisbane"
    case perth = "Australia/Perth"
    case tokyo = "Asia/Tokyo"
    case seoul = "Asia/Seoul"
    case beijing = "Asia/Shanghai"
    case hongKong = "Asia/Hong_Kong"
    case taipei = "Asia/Taipei"
    case singapore = "Asia/Singapore"
    case bangkok = "Asia/Bangkok"
    case jakarta = "Asia/Jakarta"
    case delhi = "Asia/Kolkata"
    case dubai = "Asia/Dubai"
    case moscow = "Europe/Moscow"
    case istanbul = "Europe/Istanbul"
    case cairo = "Africa/Cairo"
    case johannesburg = "Africa/Johannesburg"
    case athens = "Europe/Athens"
    case berlin = "Europe/Berlin"
    case paris = "Europe/Paris"
    case rome = "Europe/Rome"
    case madrid = "Europe/Madrid"
    case amsterdam = "Europe/Amsterdam"
    case zurich = "Europe/Zurich"
    case stockholm = "Europe/Stockholm"
    case london = "Europe/London"
    case lisbon = "Europe/Lisbon"
    case utc = "UTC"
    case saoPaulo = "America/Sao_Paulo"
    case newYork = "America/New_York"
    case toronto = "America/Toronto"
    case chicago = "America/Chicago"
    case mexicoCity = "America/Mexico_City"
    case denver = "America/Denver"
    case losAngeles = "America/Los_Angeles"
    case vancouver = "America/Vancouver"
    case honolulu = "Pacific/Honolulu"

    var timeZone: TimeZone {
        self == .local ? .current : TimeZone(identifier: rawValue) ?? .gmt
    }

    var name: String {
        switch self {
        case .local: "本地"
        case .auckland: "奥克兰"
        case .sydney: "悉尼"
        case .brisbane: "布里斯班"
        case .perth: "珀斯"
        case .tokyo: "东京"
        case .seoul: "首尔"
        case .beijing: "北京"
        case .hongKong: "香港"
        case .taipei: "台北"
        case .singapore: "新加坡"
        case .bangkok: "曼谷"
        case .jakarta: "雅加达"
        case .delhi: "新德里"
        case .dubai: "迪拜"
        case .moscow: "莫斯科"
        case .istanbul: "伊斯坦布尔"
        case .cairo: "开罗"
        case .johannesburg: "约翰内斯堡"
        case .athens: "雅典"
        case .berlin: "柏林"
        case .paris: "巴黎"
        case .rome: "罗马"
        case .madrid: "马德里"
        case .amsterdam: "阿姆斯特丹"
        case .zurich: "苏黎世"
        case .stockholm: "斯德哥尔摩"
        case .london: "伦敦"
        case .lisbon: "里斯本"
        case .utc: "UTC"
        case .saoPaulo: "圣保罗"
        case .newYork: "纽约"
        case .toronto: "多伦多"
        case .chicago: "芝加哥"
        case .mexicoCity: "墨西哥城"
        case .denver: "丹佛"
        case .losAngeles: "洛杉矶"
        case .vancouver: "温哥华"
        case .honolulu: "檀香山"
        }
    }

    /// The city saved in a widget's configuration, by name or by time zone identifier.
    init?(configured text: String) {
        guard let city = City(rawValue: text) ?? City.allCases.first(where: { $0.name == text }) else {
            return nil
        }
        self = city
    }
}
