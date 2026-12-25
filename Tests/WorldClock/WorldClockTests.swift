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
