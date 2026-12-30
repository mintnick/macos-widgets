import AppKit
import CoreLocation
import MapKit
import Observation
import WidgetKit

/// Finds where the Mac is for the ride widget, which can't ask for permission itself.
///
/// Looks at launch and after waking, since a Mac rarely travels while awake.
@MainActor
@Observable
final class RideLocator: NSObject, CLLocationManagerDelegate {
    private(set) var place = RidePlace.load()
    private(set) var errorMessage: String?

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var retry: Task<Void, Never>?
    /// Moving less than this keeps the forecast, in metres.
    private static let nearby = 3000.0

    override init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        // Also reports the current permission straight away, which starts the first search.
        manager.delegate = self
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    }

    @objc private func didWake() { locate() }

    func locate() {
        retry?.cancel()
        retry = nil
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .denied, .restricted: errorMessage = "没有定位权限"
        default: manager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated { locate() }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        MainActor.assumeIsolated { _ = Task { await update(to: location) } }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        let message = error.localizedDescription
        MainActor.assumeIsolated {
            errorMessage = "定位失败：\(message)"
            retryLater()
        }
    }

    private func update(to location: CLLocation) async {
        errorMessage = nil
        if let place, place.city != nil,
           location.distance(from: CLLocation(latitude: place.latitude, longitude: place.longitude)) < Self.nearby {
            return
        }
        let city = await Self.city(at: location)
        let new = RidePlace(
            city: city, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        if city == nil { retryLater() }
        guard new != place else { return }
        do {
            try new.save()
            place = new
            WidgetCenter.shared.reloadTimelines(ofKind: SettingsPage.ride.widgetKind!)
        } catch {
            errorMessage = "无法保存位置：\(error.localizedDescription)"
        }
    }

    private static func city(at location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        request.preferredLocale = Locale(identifier: "zh-Hans")
        return try? await request.mapItems.first?.addressRepresentations?.cityName
    }

    /// Right after waking, the network may not be up yet.
    private func retryLater() {
        retry?.cancel()
        retry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5 * 60))
            guard !Task.isCancelled else { return }
            self?.locate()
        }
    }
}
