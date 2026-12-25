import Foundation

/// A clock's time zone. Raw values are saved in each widget's configuration, so don't change them.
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
}
