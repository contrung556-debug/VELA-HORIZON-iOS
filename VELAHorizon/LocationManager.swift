import Foundation
import CoreLocation
import Combine

@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var coordinate: CLLocationCoordinate2D?
    @Published private(set) var speedMetersPerSecond: CLLocationSpeed = -1
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var locationError: String?

    private let manager = CLLocationManager()

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
    }

    func requestPermissionAndStart() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
        case .denied, .restricted:
            locationError = "Quyền vị trí đang bị tắt. Hãy bật trong Cài đặt iPhone."
        @unknown default:
            locationError = "Không xác định được trạng thái quyền vị trí."
        }
    }

    func recenter() {
        requestPermissionAndStart()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if manager.authorizationStatus == .authorizedAlways ||
            manager.authorizationStatus == .authorizedWhenInUse {
            manager.startUpdatingLocation()
            locationError = nil
        } else if manager.authorizationStatus == .denied ||
                    manager.authorizationStatus == .restricted {
            locationError = "VELA chưa được cấp quyền truy cập vị trí."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last,
              latest.horizontalAccuracy >= 0,
              abs(latest.timestamp.timeIntervalSinceNow) < 15 else { return }
        coordinate = latest.coordinate
        speedMetersPerSecond = latest.speed >= 0 ? latest.speed : -1
        locationError = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationError = "Không lấy được GPS: \(error.localizedDescription)"
    }

    var speedKilometersPerHour: Int? {
        guard speedMetersPerSecond >= 0 else { return nil }
        return Int((speedMetersPerSecond * 3.6).rounded())
    }
}
