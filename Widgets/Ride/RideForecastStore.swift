import Foundation

/// Reads the forecast, keeping the last one for when the network is down.
enum RideForecastStore {
    struct Saved: Codable, Sendable {
        let place: RidePlace
        let forecast: RideForecast
        let fetched: Date
    }

    private static let key = "rideForecast"

    /// When reading fails, `isFresh` is false and the last forecast is returned if it was for the same spot.
    static func current(for place: RidePlace) async -> (saved: Saved?, isFresh: Bool) {
        do {
            let forecast = try RideForecast.parse(await fetch(RideForecast.url(for: place)))
            let new = Saved(place: place, forecast: forecast, fetched: .now)
            if let data = try? JSONEncoder().encode(new) { UserDefaults.standard.set(data, forKey: key) }
            return (new, true)
        } catch {
            let saved = UserDefaults.standard.data(forKey: key)
                .flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
            return (saved.flatMap { $0.place.isSameSpot(as: place) ? $0 : nil }, false)
        }
    }

    private static func fetch(_ url: URL) async throws -> Data {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
