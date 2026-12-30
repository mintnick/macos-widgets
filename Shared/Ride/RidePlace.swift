import Foundation

/// Where the Mac is, saved by the app for the desktop widget.
struct RidePlace: Codable, Equatable, Sendable {
    /// Nil when the name couldn't be looked up.
    let city: String?
    /// Rounded to about a kilometre: enough for a forecast, without giving away an address.
    let latitude: Double
    let longitude: Double

    init(city: String?, latitude: Double, longitude: Double) {
        self.city = city
        self.latitude = (latitude * 100).rounded() / 100
        self.longitude = (longitude * 100).rounded() / 100
    }

    func isSameSpot(as other: RidePlace) -> Bool {
        latitude == other.latitude && longitude == other.longitude
    }

    /// In the real home folder, which isn't what a sandboxed process gets from `FileManager`.
    /// The widget is allowed to read this folder in `WidgetExtension.entitlements`.
    static var file: URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(filePath: home).appending(path: "Library/Application Support/MacWidgets/ride-place.json")
    }

    static func load(from file: URL = file) -> RidePlace? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(RidePlace.self, from: $0) }
    }

    func save(to file: URL = file) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: file, options: .atomic)
    }
}
