import Foundation

/// Keeps the last calendar read from NYSE and checks for a new one twice a day.
enum MarketCalendarStore {
    private struct Saved: Codable {
        let calendar: MarketCalendar
        let fetched: Date
    }

    private static let key = "nyseCalendar"

    /// Never fails: falls back to the last calendar read, then to the built-in holiday rules.
    static func current() async -> MarketCalendar {
        let saved = UserDefaults.standard.data(forKey: key)
            .flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
        if let saved, abs(saved.fetched.timeIntervalSinceNow) < 12 * 60 * 60 { return saved.calendar }

        guard let calendar = await fetch() else { return saved?.calendar ?? MarketCalendar() }
        if let data = try? JSONEncoder().encode(Saved(calendar: calendar, fetched: .now)) {
            UserDefaults.standard.set(data, forKey: key)
        }
        return calendar
    }

    private static func fetch() async -> MarketCalendar? {
        let request = URLRequest(
            url: NYSECalendarPage.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        return NYSECalendarPage.parse(String(decoding: data, as: UTF8.self))
    }
}
