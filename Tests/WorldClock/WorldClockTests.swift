import Foundation
import Testing

struct WorldClockTests {
    private let auckland = City.auckland.timeZone

    private func date(_ iso: String) throws -> Date {
        try Date(iso, strategy: .iso8601)
    }

    private func reading(_ iso: String, _ city: City) throws -> ClockReading {
        ClockReading(at: try date(iso), in: city.timeZone, localTimeZone: auckland)
    }

    @Test func showsTwentyFourHourTimeAndDay() throws {
        // 13:05 on the 26th in Auckland.
        let moment = "2026-12-26T00:05:00Z"
        #expect(try reading(moment, .auckland).time == "13:05")
        #expect(try reading(moment, .auckland).dayOffset == 0)
        #expect(try reading(moment, .london).time == "00:05")
        #expect(try reading(moment, .london).dayOffset == 0)
        #expect(try reading(moment, .newYork).time == "19:05")
        #expect(try reading(moment, .newYork).dayOffset == -1)
    }

    @Test func showsTwelveHourTime() throws {
        func reading(_ iso: String) throws -> ClockReading {
            ClockReading(at: try date(iso), in: .gmt, style: .twelve, localTimeZone: .gmt)
        }
        for (hour, time, half) in [
            ("00", "12:05", "AM"), ("09", "9:05", "AM"), ("12", "12:05", "PM"), ("23", "11:05", "PM"),
        ] {
            let result = try reading("2026-12-26T\(hour):05:00Z")
            #expect(result.time == time)
            #expect(result.halfOfDay == half)
        }
        #expect(ClockReading(at: try date("2026-12-26T09:05:00Z"), in: .gmt).halfOfDay == nil)
    }

    @Test func codesFollowDaylightSaving() throws {
        let january = try date("2027-01-15T12:00:00Z")
        let july = try date("2027-07-15T12:00:00Z")
        #expect(City.newYork.code(at: january) == "EST")
        #expect(City.newYork.code(at: july) == "EDT")
        #expect(City.auckland.code(at: january) == "NZDT")
        #expect(City.auckland.code(at: july) == "NZST")
        #expect(City.local.code(at: january, localTimeZone: auckland) == "NZDT")
        // A zone that isn't in the list still gets a label.
        let nepal = try #require(TimeZone(identifier: "Asia/Kathmandu"))
        #expect(City.local.code(at: january, localTimeZone: nepal) == "GMT+5:45")
    }

    @Test func showsOffsetFromUTC() throws {
        let january = try date("2027-01-15T12:00:00Z")
        let july = try date("2027-07-15T12:00:00Z")
        #expect(City.utc.utcOffset(at: january) == "+0")
        #expect(City.auckland.utcOffset(at: january) == "+13")
        #expect(City.auckland.utcOffset(at: july) == "+12")
        #expect(City.newYork.utcOffset(at: january) == "−5")
        #expect(City.newYork.utcOffset(at: july) == "−4")
        #expect(City.delhi.utcOffset(at: january) == "+5:30")
    }

    @Test func comparesWithLocalTime() throws {
        let january = try date("2027-01-15T12:00:00Z")
        let tokyo = City.tokyo.timeZone
        #expect(City.auckland.secondsAhead(at: january, localTimeZone: tokyo) == 4 * 3600)
        #expect(City.seoul.secondsAhead(at: january, localTimeZone: tokyo) == 0)
        #expect(City.newYork.secondsAhead(at: january, localTimeZone: tokyo) == -14 * 3600)
        #expect(City.local.secondsAhead(at: january) == 0)
    }

    @Test func dayOffsetCrossesYearEnd() throws {
        let moment = try date("2026-12-31T12:00:00Z")
        let ahead = ClockReading(at: moment, in: auckland, localTimeZone: City.newYork.timeZone)
        #expect(ahead == ClockReading(at: moment, in: auckland, localTimeZone: City.london.timeZone))
        #expect(ahead.time == "01:00")
        #expect(ahead.dayOffset == 1)
    }

    @Test func followsDaylightSaving() throws {
        #expect(try reading("2026-01-15T12:00:00Z", .london).time == "12:00")
        #expect(try reading("2026-07-15T12:00:00Z", .london).time == "13:00")
    }

    @Test func everyCityHasATimeZone() {
        for city in City.allCases where city != .local {
            #expect(TimeZone(identifier: city.rawValue) != nil, "\(city)")
        }
    }

    @Test func readsConfiguredCity() {
        #expect(City(configured: "UTC") == .utc)
        #expect(City(configured: "Europe/London") == .london)
        #expect(City(configured: "不存在") == nil)
        for city in City.allCases {
            #expect(City(configured: city.name) == city)
        }
    }

    @Test func redrawsOnTheMinute() throws {
        let start = try date("2026-12-26T00:05:42Z")
        #expect(ClockSchedule.minutes(from: start, count: 3) == [
            start, try date("2026-12-26T00:06:00Z"), try date("2026-12-26T00:07:00Z"),
        ])
    }
}
