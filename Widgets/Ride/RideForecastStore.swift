import Foundation

/// Reads the forecast, keeping the last one for when the network is down.
enum RideForecastStore {
    struct Saved: Codable, Sendable {
        let place: RidePlace
        let forecast: RideForecast
        let fetched: Date
    }

    enum Result: Sendable {
        case forecast(Saved)
        case unknownPlace
        case failed
    }

    static func current(for query: String) async -> Result {
        // Each widget can have its own city.
        let key = "rideForecast.\(query)"
        let saved = UserDefaults.standard.data(forKey: key)
            .flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
        do {
            guard let place = try await place(for: query, saved: saved) else { return .unknownPlace }
            let forecast = try RideForecast.parse(await fetch(RideForecast.url(for: place)))
            let new = Saved(place: place, forecast: forecast, fetched: .now)
            if let data = try? JSONEncoder().encode(new) { UserDefaults.standard.set(data, forKey: key) }
            return .forecast(new)
        } catch {
            return saved.map(Result.forecast) ?? .failed
        }
    }

    private static func place(for query: String, saved: Saved?) async throws -> RidePlace? {
        if query == RidePlace.auckland.name { return .auckland }
        if let saved { return saved.place }
        return try RidePlace.parseSearch(await fetch(RidePlace.searchURL(for: query)))
    }

    private static func fetch(_ url: URL) async throws -> Data {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
