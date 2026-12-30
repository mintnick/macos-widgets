import Foundation

/// When riding counts as unsafe. Change the limits here.
enum RideLimits {
    /// The hours of the day that matter, in the place's own time.
    static let ridingHours = 7..<19
    /// Millimetres in an hour; the smallest amount the forecast reports.
    static let rain = 0.1
    /// Percent.
    static let rainChance = 50.0
    /// Kilometres an hour.
    static let wind = 30.0
    static let gust = 50.0
}

/// Whether one day is fit for riding. Today counts only the hours that are left.
enum RideAdvice: Equatable, Sendable {
    /// Today's riding hours have passed.
    case over
    /// The forecast doesn't cover the whole day.
    case unknown
    case known(RideDay)

    /// - Parameter day: 0 for today, 1 for tomorrow.
    init(day: Int, at now: Date, forecast: RideForecast) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = forecast.timeZone
        let date = calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: now))!
        let wanted = RideLimits.ridingHours
            .map { calendar.date(bySettingHour: $0, minute: 0, second: 0, of: date)! }
            .filter { $0.addingTimeInterval(60 * 60) > now }
        guard !wanted.isEmpty else { self = .over; return }

        let hours = forecast.hours.filter { wanted.contains($0.start) }
        guard hours.count == wanted.count else { self = .unknown; return }

        let wet = hours.filter { $0.rain >= RideLimits.rain || $0.rainChance >= RideLimits.rainChance }
            .map { calendar.component(.hour, from: $0.start) }
        self = .known(RideDay(
            wetHours: wet.isEmpty ? nil : wet.min()!..<wet.max()! + 1,
            rainChance: hours.map(\.rainChance).max()!,
            wind: hours.map(\.wind).max()!,
            gust: hours.map(\.gust).max()!))
    }
}

/// The worst of a day's riding hours.
struct RideDay: Equatable, Sendable {
    /// From the first wet hour to the end of the last; it may be dry in between.
    let wetHours: Range<Int>?
    let rainChance: Double
    let wind: Double
    let gust: Double

    var isWet: Bool { wetHours != nil }
    var isWindy: Bool { wind >= RideLimits.wind || gust >= RideLimits.gust }
    var isSuitable: Bool { !isWet && !isWindy }

    var rainText: String {
        let chance = "\(Int(rainChance.rounded()))%"
        guard let wetHours else { return "无雨 · 概率 \(chance)" }
        return "\(wetHours.lowerBound)–\(wetHours.upperBound)点有雨 · \(chance)"
    }

    /// Rounded down, so a number never reads as over the limit when it isn't.
    var windText: String { "风 \(Int(wind)) · 阵风 \(Int(gust)) km/h" }
}
