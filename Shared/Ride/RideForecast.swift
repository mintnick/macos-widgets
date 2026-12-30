import Foundation

/// Hourly rain and wind from Open-Meteo.
struct RideForecast: Codable, Equatable, Sendable {
    /// The weather during the hour that begins at `start`.
    struct Hour: Codable, Equatable, Sendable {
        let start: Date
        /// Millimetres.
        let rain: Double
        /// Percent.
        let rainChance: Double
        /// Kilometres an hour.
        let wind: Double
        let gust: Double
    }

    let timeZone: TimeZone
    let hours: [Hour]

    static func url(for place: RidePlace) -> URL {
        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            .init(name: "latitude", value: "\(place.latitude)"),
            .init(name: "longitude", value: "\(place.longitude)"),
            .init(name: "hourly", value: "precipitation,precipitation_probability,wind_speed_10m,wind_gusts_10m"),
            .init(name: "wind_speed_unit", value: "kmh"),
            .init(name: "timeformat", value: "unixtime"),
            .init(name: "timezone", value: "auto"),
            .init(name: "forecast_days", value: "3"),
        ]
        return url.url!
    }

    /// Rain and gusts are reported for the hour before each timestamp, wind for the moment itself.
    /// Hours with a missing value are left out, so they never count as good weather.
    static func parse(_ data: Data) throws -> RideForecast {
        struct Response: Decodable {
            struct Hourly: Decodable {
                let time: [Double]
                let precipitation: [Double?]
                let precipitation_probability: [Double?]
                let wind_speed_10m: [Double?]
                let wind_gusts_10m: [Double?]
            }
            let timezone: String
            let hourly: Hourly
        }
        let response = try JSONDecoder().decode(Response.self, from: data)
        let hourly = response.hourly
        let count = hourly.time.count
        guard let timeZone = TimeZone(identifier: response.timezone),
              [hourly.precipitation, hourly.precipitation_probability, hourly.wind_speed_10m, hourly.wind_gusts_10m]
                  .allSatisfy({ $0.count == count })
        else { throw URLError(.cannotParseResponse) }

        let hours = (0..<max(0, count - 1)).compactMap { index -> Hour? in
            guard let rain = hourly.precipitation[index + 1],
                  let chance = hourly.precipitation_probability[index + 1],
                  let gust = hourly.wind_gusts_10m[index + 1],
                  let before = hourly.wind_speed_10m[index],
                  let after = hourly.wind_speed_10m[index + 1]
            else { return nil }
            return Hour(
                start: Date(timeIntervalSince1970: hourly.time[index]),
                rain: rain, rainChance: chance, wind: max(before, after), gust: gust)
        }
        return RideForecast(timeZone: timeZone, hours: hours)
    }
}
