import Foundation

enum MarketSession: Sendable {
    case overnight, preMarket, regular, afterHours, closed
}

/// Turns the calendar into sessions. Hours are those of Nasdaq and NYSE Arca since 6 December 2026,
/// in New York time: overnight 21:00–4:00, then a break from 20:00 to 21:00 each evening.
struct MarketSchedule: Sendable {
    let calendar: MarketCalendar

    /// Part of one New York day, in minutes since midnight.
    struct Segment: Equatable, Sendable {
        let session: MarketSession
        let minutes: Range<Int>
    }

    /// The whole day, midnight to midnight, without gaps.
    func segments(on day: MarketDay) -> [Segment] {
        var segments: [Segment] = []
        func add(_ session: MarketSession, until end: Int) {
            segments.append(Segment(session: session, minutes: (segments.last?.minutes.upperBound ?? 0)..<end))
        }
        if calendar.isTradingDay(day) {
            let early = calendar.closesEarly(day)
            add(.overnight, until: 4 * 60)
            add(.preMarket, until: 9 * 60 + 30)
            add(.regular, until: (early ? 13 : 16) * 60)
            add(.afterHours, until: (early ? 17 : 20) * 60)
        }
        // The overnight session belongs to the next trading day, so there is none before a holiday.
        if calendar.isTradingDay(day.adding(days: 1)) {
            add(.closed, until: 21 * 60)
            add(.overnight, until: 24 * 60)
        } else {
            add(.closed, until: 24 * 60)
        }
        return segments
    }

    struct Period: Equatable, Sendable {
        let session: MarketSession
        let start: Date
        let end: Date

        /// Rounded up, so the last minute counts as 1.
        func minutesLeft(at date: Date) -> Int {
            max(0, Int((end.timeIntervalSince(date) / 60).rounded(.up)))
        }
    }

    /// The session at `date`, joined across midnight: a weekend is one long closed period.
    func period(at date: Date) -> Period {
        let today = MarketDay(containing: date)
        var current: Period?
        // Starts a day early to find when an overnight session began. No closure lasts two weeks.
        for offset in -1...14 {
            let day = today.adding(days: offset)
            for segment in segments(on: day) {
                let start = day.at(minute: segment.minutes.lowerBound)
                let end = day.at(minute: segment.minutes.upperBound)
                if let period = current, period.session == segment.session {
                    current = Period(session: period.session, start: period.start, end: end)
                } else if let period = current, date < period.end {
                    return period
                } else {
                    current = Period(session: segment.session, start: start, end: end)
                }
            }
        }
        return current ?? Period(session: .closed, start: date, end: date)
    }

    enum Milestone: Equatable, Sendable {
        case opens(MarketSession), closes(MarketSession)
    }

    /// What happens when `period` ends. Before the market opens, the opening matters more than
    /// the end of pre-market trading.
    func milestone(ending period: Period) -> Milestone {
        switch period.session {
        case .closed, .preMarket: .opens(self.period(at: period.end).session)
        case .overnight, .regular, .afterHours: .closes(period.session)
        }
    }

    /// The trading day `date` falls on. It starts with the overnight session the evening before.
    func tradingDay(at date: Date) -> MarketDay? {
        let today = MarketDay(containing: date)
        let tomorrow = today.adding(days: 1)
        if date >= today.at(minute: 21 * 60), calendar.isTradingDay(tomorrow) { return tomorrow }
        return calendar.isTradingDay(today) ? today : nil
    }

    func nextTradingDay(after date: Date) -> MarketDay? {
        let today = MarketDay(containing: date)
        return (1...14).lazy.map { today.adding(days: $0) }.first(where: calendar.isTradingDay)
    }

    /// The four sessions of a trading day, from the evening before until after-hours trading ends.
    func sessions(of day: MarketDay) -> [Period] {
        segments(on: day).prefix { $0.session != .closed }.map { segment in
            Period(
                session: segment.session,
                start: segment.session == .overnight
                    ? day.adding(days: -1).at(minute: 21 * 60) : day.at(minute: segment.minutes.lowerBound),
                end: day.at(minute: segment.minutes.upperBound))
        }
    }

    /// `date`, then the start of every minute until `end`. Sessions change on the minute.
    func redraws(from date: Date, until end: Date) -> [Date] {
        let nextMinute = ((date.timeIntervalSinceReferenceDate / 60).rounded(.down) + 1) * 60
        return [date] + stride(from: nextMinute, to: end.timeIntervalSinceReferenceDate, by: 60)
            .map(Date.init(timeIntervalSinceReferenceDate:))
    }
}
