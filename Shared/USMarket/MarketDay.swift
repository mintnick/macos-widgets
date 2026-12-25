import Foundation

/// A calendar date in New York, without a time.
struct MarketDay: Hashable, Codable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    static let newYork: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .gmt
        return calendar
    }()

    init(_ year: Int, _ month: Int, _ day: Int) {
        (self.year, self.month, self.day) = (year, month, day)
    }

    init(containing date: Date) {
        let parts = Self.newYork.dateComponents([.year, .month, .day], from: date)
        self.init(parts.year ?? 0, parts.month ?? 1, parts.day ?? 1)
    }

    /// The moment the clock in New York shows this many minutes past midnight. 24:00 is the next day.
    func at(minute: Int) -> Date {
        let parts = DateComponents(
            year: year, month: month, day: day + minute / 1440, hour: minute % 1440 / 60, minute: minute % 60)
        return Self.newYork.date(from: parts) ?? .distantPast
    }

    func adding(days: Int) -> MarketDay {
        // Noon, so daylight saving changes can't move the date.
        MarketDay(containing: MarketDay(year, month, day + days).at(minute: 12 * 60))
    }

    /// 1 is Sunday, 7 is Saturday.
    var weekday: Int {
        Self.newYork.component(.weekday, from: at(minute: 12 * 60))
    }

    var isWeekend: Bool { weekday == 1 || weekday == 7 }
}
