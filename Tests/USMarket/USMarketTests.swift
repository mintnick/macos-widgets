import Foundation
import Testing

struct USMarketTests {
    private let schedule = MarketSchedule(calendar: MarketCalendar())

    private func date(_ iso: String) throws -> Date {
        try Date(iso, strategy: .iso8601)
    }

    private func check(
        _ moment: String, _ session: MarketSession, until end: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let period = schedule.period(at: try date(moment))
        #expect(period.session == session, sourceLocation: sourceLocation)
        #expect(period.end == (try date(end)), sourceLocation: sourceLocation)
    }

    /// The dates on nyse.com, read on 25 December 2026.
    @Test func rulesMatchPublishedCalendar() {
        func days(_ year: Int, _ list: [(Int, Int)]) -> Set<MarketDay> {
            Set(list.map { MarketDay(year, $0.0, $0.1) })
        }
        #expect(MarketCalendar.rules(for: 2026) == .init(
            holidays: days(2026, [(1, 1), (1, 19), (2, 16), (4, 3), (5, 25), (6, 19), (7, 3), (9, 7), (11, 26), (12, 25)]),
            earlyCloses: days(2026, [(11, 27), (12, 24)])))
        #expect(MarketCalendar.rules(for: 2027) == .init(
            holidays: days(2027, [(1, 1), (1, 18), (2, 15), (3, 26), (5, 31), (6, 18), (7, 5), (9, 6), (11, 25), (12, 24)]),
            earlyCloses: days(2027, [(11, 26)])))
        #expect(MarketCalendar.rules(for: 2028) == .init(
            holidays: days(2028, [(1, 17), (2, 21), (4, 14), (5, 29), (6, 19), (7, 4), (9, 4), (11, 23), (12, 25)]),
            earlyCloses: days(2028, [(7, 3), (11, 24)])))
    }

    @Test func ordinaryDay() throws {
        try check("2026-12-15T03:00:00-05:00", .overnight, until: "2026-12-15T04:00:00-05:00")
        try check("2026-12-15T04:00:00-05:00", .preMarket, until: "2026-12-15T09:30:00-05:00")
        try check("2026-12-15T09:30:00-05:00", .regular, until: "2026-12-15T16:00:00-05:00")
        try check("2026-12-15T16:00:00-05:00", .afterHours, until: "2026-12-15T20:00:00-05:00")
        try check("2026-12-15T20:30:00-05:00", .closed, until: "2026-12-15T21:00:00-05:00")
        try check("2026-12-15T21:00:00-05:00", .overnight, until: "2026-12-16T04:00:00-05:00")
    }

    @Test func overnightStartsTheEveningBefore() throws {
        #expect(schedule.period(at: try date("2026-12-16T01:00:00-05:00")).start == (try date("2026-12-15T21:00:00-05:00")))
    }

    @Test func christmasRunsIntoTheWeekend() throws {
        try check("2026-12-24T12:00:00-05:00", .regular, until: "2026-12-24T13:00:00-05:00")
        try check("2026-12-24T13:00:00-05:00", .afterHours, until: "2026-12-24T17:00:00-05:00")
        try check("2026-12-24T22:00:00-05:00", .closed, until: "2026-12-27T21:00:00-05:00")
    }

    @Test func midweekHolidayReopensThatEvening() throws {
        try check("2026-11-25T21:30:00-05:00", .closed, until: "2026-11-26T21:00:00-05:00")
        try check("2026-11-26T21:00:00-05:00", .overnight, until: "2026-11-27T04:00:00-05:00")
    }

    @Test func daylightSavingChangesOverTheWeekend() throws {
        // The clocks go forward on Sunday 14 March 2027 and back on Sunday 7 November 2027.
        try check("2027-03-13T12:00:00-05:00", .closed, until: "2027-03-14T21:00:00-04:00")
        try check("2027-03-15T10:00:00-04:00", .regular, until: "2027-03-15T16:00:00-04:00")
        try check("2027-11-06T12:00:00-04:00", .closed, until: "2027-11-07T21:00:00-05:00")
    }

    @Test func segmentsCoverTheDay() {
        for offset in 0..<800 {
            let segments = schedule.segments(on: MarketDay(2026, 12, 6).adding(days: offset))
            #expect(segments.first?.minutes.lowerBound == 0)
            #expect(segments.last?.minutes.upperBound == 1440)
        }
    }

    @Test func redrawsOnTheMinute() throws {
        let dates = schedule.redraws(from: try date("2026-12-15T15:58:10-05:00"), until: try date("2026-12-15T16:01:00-05:00"))
        #expect(dates == [
            try date("2026-12-15T15:58:10-05:00"), try date("2026-12-15T15:59:00-05:00"),
            try date("2026-12-15T16:00:00-05:00"),
        ])
    }

    @Test func countsMinutesLeft() throws {
        func left(_ iso: String) throws -> Int {
            let moment = try date(iso)
            return schedule.period(at: moment).minutesLeft(at: moment)
        }
        #expect(try left("2026-12-15T09:30:00-05:00") == 390)
        #expect(try left("2026-12-15T15:58:10-05:00") == 2)
        #expect(try left("2026-12-15T15:59:00-05:00") == 1)
        #expect(try left("2026-12-15T16:00:00-05:00") == 240)
    }

    @Test func namesTheNextMilestone() throws {
        func next(_ iso: String) throws -> MarketSchedule.Milestone {
            schedule.milestone(ending: schedule.period(at: try date(iso)))
        }
        #expect(try next("2026-12-15T03:00:00-05:00") == .closes(.overnight))
        #expect(try next("2026-12-15T05:00:00-05:00") == .opens(.regular))
        #expect(try next("2026-12-15T10:00:00-05:00") == .closes(.regular))
        #expect(try next("2026-12-15T17:00:00-05:00") == .closes(.afterHours))
        #expect(try next("2026-12-15T20:30:00-05:00") == .opens(.overnight))
        #expect(try next("2026-12-25T12:00:00-05:00") == .opens(.overnight))
    }

    @Test func tradingDayStartsTheEveningBefore() throws {
        #expect(schedule.tradingDay(at: try date("2026-12-15T20:59:00-05:00")) == MarketDay(2026, 12, 15))
        #expect(schedule.tradingDay(at: try date("2026-12-15T21:00:00-05:00")) == MarketDay(2026, 12, 16))
        #expect(schedule.tradingDay(at: try date("2026-12-24T22:00:00-05:00")) == MarketDay(2026, 12, 24))
        #expect(schedule.tradingDay(at: try date("2026-12-25T12:00:00-05:00")) == nil)
        #expect(schedule.tradingDay(at: try date("2026-12-27T20:59:00-05:00")) == nil)
        #expect(schedule.tradingDay(at: try date("2026-12-27T21:00:00-05:00")) == MarketDay(2026, 12, 28))
        #expect(schedule.nextTradingDay(after: try date("2026-12-25T12:00:00-05:00")) == MarketDay(2026, 12, 28))
    }

    @Test func tradingDayHasFourSessionsWithoutGaps() throws {
        for day in [MarketDay(2026, 12, 15), MarketDay(2026, 12, 24), MarketDay(2027, 3, 15)] {
            let sessions = schedule.sessions(of: day)
            #expect(sessions.map(\.session) == [.overnight, .preMarket, .regular, .afterHours])
            #expect(zip(sessions, sessions.dropFirst()).allSatisfy { $0.end == $1.start })
        }
        let first = try #require(schedule.sessions(of: MarketDay(2026, 12, 15)).first)
        #expect(first.start == (try date("2026-12-14T21:00:00-05:00")))
    }

    @Test func readsPublishedPage() throws {
        let names = ["January 1", "January 18", "February 15", "March 26", "May 31", "June 18", "July 5", "September 6", "November 25"]
        let rows = names.map { "<tr><th>Holiday</th><td><p>Friday, <span>\($0)</span><sup>3</sup></p></td></tr>" }.joined()
        let page = """
        <script>"<table>"</script><table><thead><tr><th>Holiday<sup>1</sup></th><th>2027</th></tr></thead>\(rows)</table>
        <p>5 Each market will close early at 1:00 p.m. (1:15 p.m. for eligible options) on Friday, July 2, 2027.
        NYSE American Equities late trading sessions will close at 5:00 p.m.</p>
        <p>6 Each market will close early at 1:00 p.m. (1:15 p.m. for eligible options) on Friday, November 26, 2027,
        respectively. NYSE American Equities late trading sessions will close at 5:00 p.m. on March 1, 2027.</p>
        """
        let calendar = try #require(NYSECalendarPage.parse(page))
        #expect(calendar.published[2027]?.holidays.count == 9)
        #expect(calendar.published[2027]?.earlyCloses == [MarketDay(2027, 7, 2), MarketDay(2027, 11, 26)])
        // Published dates win over the rules, which would close on 24 December.
        #expect(calendar.isTradingDay(MarketDay(2027, 12, 24)))
        #expect(!calendar.isTradingDay(MarketDay(2028, 12, 25)))
    }

    @Test func rejectsUnfamiliarPage() {
        #expect(NYSECalendarPage.parse("<table><tr><th>Holiday</th><th>2027</th></tr></table>") == nil)
        #expect(NYSECalendarPage.parse("Something else entirely") == nil)
    }
}
