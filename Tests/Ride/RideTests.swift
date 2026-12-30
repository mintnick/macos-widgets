import Foundation
import Testing

struct RideTests {
    private let zone = TimeZone(identifier: "Pacific/Auckland")!

    /// Midnight on 31 December 2026 in Auckland.
    private let midnight = Date(timeIntervalSince1970: 1_798_628_400)

    private func time(_ hour: Double) -> Date { midnight.addingTimeInterval(hour * 3600) }

    /// Two calm, dry days, except for the hours given (24 is midnight tomorrow).
    private func forecast(
        rain: [Int: Double] = [:], chance: [Int: Double] = [:], wind: [Int: Double] = [:], gust: [Int: Double] = [:],
        missing: Set<Int> = []
    ) -> RideForecast {
        RideForecast(timeZone: zone, hours: (0..<48).filter { !missing.contains($0) }.map {
            .init(start: time(Double($0)), rain: rain[$0] ?? 0, rainChance: chance[$0] ?? 5,
                  wind: wind[$0] ?? 10, gust: gust[$0] ?? 20)
        })
    }

    private func ride(_ day: Int, at hour: Double, _ forecast: RideForecast) throws -> RideDay {
        guard case .known(let ride) = RideAdvice(day: day, at: time(hour), forecast: forecast) else {
            throw URLError(.unknown)
        }
        return ride
    }

    @Test func calmDryDaysAreSuitable() throws {
        #expect(try ride(0, at: 6, forecast()).isSuitable)
        #expect(try ride(1, at: 6, forecast()).isSuitable)
    }

    @Test func rainOrAHighChanceOfItIsUnsuitable() throws {
        let rain = try ride(0, at: 6, forecast(rain: [14: 0.1, 16: 2]))
        #expect(!rain.isSuitable && !rain.isWindy)
        #expect(rain.rainText == "14–17点有雨 · 5%")
        #expect(try !ride(0, at: 6, forecast(chance: [9: 50])).isSuitable)
        #expect(try ride(0, at: 6, forecast(chance: [9: 49])).isSuitable)
    }

    @Test func windAndGustsHaveTheirOwnLimits() throws {
        #expect(try ride(0, at: 6, forecast(wind: [9: 29.9], gust: [9: 49.9])).isSuitable)
        #expect(try !ride(0, at: 6, forecast(wind: [9: 30])).isSuitable)
        #expect(try !ride(0, at: 6, forecast(gust: [9: 50])).isSuitable)
    }

    @Test func onlyRidingHoursStillAheadCount() throws {
        #expect(try ride(0, at: 0, forecast(rain: [6: 5, 19: 5])).isSuitable)
        #expect(try !ride(0, at: 9.9, forecast(rain: [9: 5])).isSuitable)
        #expect(try ride(0, at: 10, forecast(rain: [9: 5])).isSuitable)
        #expect(RideAdvice(day: 0, at: time(19), forecast: forecast()) == .over)
    }

    @Test func tomorrowIsSeparateFromToday() throws {
        let forecast = forecast(rain: [24 + 8: 1])
        #expect(try ride(0, at: 6, forecast).isSuitable)
        #expect(try !ride(1, at: 6, forecast).isSuitable)
    }

    @Test func missingHoursAreNeverSuitable() {
        #expect(RideAdvice(day: 0, at: time(6), forecast: forecast(missing: [12])) == .unknown)
        #expect(RideAdvice(day: 1, at: time(30), forecast: forecast()) == .unknown)
    }

    /// Rain and gusts belong to the hour before their timestamp.
    @Test func parsesForecast() throws {
        let json = """
            {"timezone":"Pacific/Auckland","hourly":{"time":[1798628400,1798632000,1798635600],
            "precipitation":[9,0.5,null],"precipitation_probability":[90,40,10],
            "wind_speed_10m":[12,8,7],"wind_gusts_10m":[99,25,20]}}
            """
        let forecast = try RideForecast.parse(Data(json.utf8))
        #expect(forecast.timeZone == zone)
        #expect(forecast.hours == [.init(start: midnight, rain: 0.5, rainChance: 40, wind: 12, gust: 25)])
    }

    @Test func placesAreRoundedAndSurviveSaving() throws {
        let place = RidePlace(city: "惠灵顿", latitude: -41.28664, longitude: 174.77557)
        #expect(place.latitude == -41.29 && place.longitude == 174.78)
        #expect(place.isSameSpot(as: RidePlace(city: nil, latitude: -41.29, longitude: 174.78)))

        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID())/place.json")
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        #expect(RidePlace.load(from: file) == nil)
        try place.save(to: file)
        #expect(RidePlace.load(from: file) == place)
    }
}
