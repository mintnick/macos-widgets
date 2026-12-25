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

    /// `date`, then every five minutes and every session change until `end`.
    func redraws(from date: Date, until end: Date) -> [Date] {
        let step = 5.0 * 60
        var dates = [date]
        var change = period(at: date).end
        while let last = dates.last {
            let tick = Date(timeIntervalSinceReferenceDate:
                ((last.timeIntervalSinceReferenceDate / step).rounded(.down) + 1) * step)
            let next = min(tick, change)
            guard next < end, next > last else { break }
            dates.append(next)
            if next == change { change = period(at: next).end }
        }
        return dates
    }
}
