/// Which days US stocks trade. Uses the dates NYSE publishes, and its holiday rules for any year
/// it hasn't published or when offline.
struct MarketCalendar: Codable, Equatable, Sendable {
    struct Year: Codable, Equatable, Sendable {
        var holidays: Set<MarketDay>
        /// Regular trading ends at 13:00 and after-hours at 17:00.
        var earlyCloses: Set<MarketDay>
    }

    var published: [Int: Year] = [:]

    func isTradingDay(_ day: MarketDay) -> Bool {
        !day.isWeekend && !year(day.year).holidays.contains(day)
    }

    func closesEarly(_ day: MarketDay) -> Bool {
        isTradingDay(day) && year(day.year).earlyCloses.contains(day)
    }

    private func year(_ year: Int) -> Year {
        published[year] ?? Self.rules(for: year)
    }

    static func rules(for year: Int) -> Year {
        /// The `nth` given weekday of a month; 2 is Monday.
        func nth(_ nth: Int, _ weekday: Int, of month: Int) -> MarketDay {
            let first = MarketDay(year, month, 1)
            return first.adding(days: (weekday - first.weekday + 7) % 7 + (nth - 1) * 7)
        }
        /// Saturday holidays move to Friday and Sunday ones to Monday.
        func observed(_ day: MarketDay) -> MarketDay {
            switch day.weekday {
            case 7: day.adding(days: -1)
            case 1: day.adding(days: 1)
            default: day
            }
        }

        let thanksgiving = nth(4, 5, of: 11)
        var holidays: Set = [
            nth(3, 2, of: 1),  // Martin Luther King Jr. Day
            nth(3, 2, of: 2),  // Washington's Birthday
            easter(year).adding(days: -2),  // Good Friday
            nth(1, 2, of: 6).adding(days: -7),  // Memorial Day, the last Monday in May
            observed(MarketDay(year, 6, 19)),
            observed(MarketDay(year, 7, 4)),
            nth(1, 2, of: 9),  // Labor Day
            thanksgiving,
            observed(MarketDay(year, 12, 25)),
        ]
        // New Year's Day on a Saturday isn't observed: that Friday belongs to the old year.
        let newYear = MarketDay(year, 1, 1)
        if newYear.weekday != 7 { holidays.insert(observed(newYear)) }

        let earlyCloses = [MarketDay(year, 7, 3), thanksgiving.adding(days: 1), MarketDay(year, 12, 24)]
            .filter { !$0.isWeekend && !holidays.contains($0) }
        return Year(holidays: holidays, earlyCloses: Set(earlyCloses))
    }

    /// Anonymous Gregorian algorithm.
    private static func easter(_ year: Int) -> MarketDay {
        let a = year % 19, b = year / 100, c = year % 100
        let d = (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
        let e = (32 + 2 * (b % 4) + 2 * (c / 4) - d - c % 4) % 7
        let f = d + e - 7 * ((a + 11 * d + 22 * e) / 451) + 114
        return MarketDay(year, f / 31, f % 31 + 1)
    }
}
