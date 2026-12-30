import Foundation

/// Where the forecast is for.
struct RidePlace: Codable, Equatable, Sendable {
    let name: String
    let country: String?
    let latitude: Double
    let longitude: Double

    /// Built in, because searching for "奥克兰" only finds Oakland in the United States.
    static let auckland = RidePlace(name: "奥克兰", country: "新西兰", latitude: -36.8485, longitude: 174.7635)

    static func searchURL(for name: String) -> URL {
        var url = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        url.queryItems = [
            .init(name: "name", value: name), .init(name: "count", value: "1"), .init(name: "language", value: "zh"),
        ]
        return url.url!
    }

    /// The best match, or nil when there is none.
    static func parseSearch(_ data: Data) throws -> RidePlace? {
        struct Response: Decodable { let results: [RidePlace]? }
        return try JSONDecoder().decode(Response.self, from: data).results?.first
    }
}
