import SwiftUI
import MapLibre
import CoreLocation

struct VelaMapView: UIViewRepresentable {
    var coordinate: CLLocationCoordinate2D?
    var recenterToken: Int = 0
    var onMapReady: ((MLNMapView) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MLNMapView {
        let map = MLNMapView(
            frame: .zero,
            styleURL: URL(string: "https://tiles.openfreemap.org/styles/liberty")
        )
        map.logoView.isHidden = true
        map.attributionButton.isHidden = false
        map.showsUserLocation = true
        map.userTrackingMode = .none
        map.setCenter(
            CLLocationCoordinate2D(latitude: 16.4637, longitude: 107.5909),
            zoomLevel: 12,
            animated: false
        )
        onMapReady?(map)
        return map
    }

    func updateUIView(_ map: MLNMapView, context: Context) {
        guard let coordinate else { return }

        // Center on the first valid GPS fix, then only recenter on an explicit request.
        let shouldCenter = !context.coordinator.hasCenteredOnUser ||
            context.coordinator.lastRecenterToken != recenterToken

        if shouldCenter {
            map.setCenter(coordinate, zoomLevel: 16, animated: true)
            context.coordinator.hasCenteredOnUser = true
            context.coordinator.lastRecenterToken = recenterToken
        }
    }

    final class Coordinator {
        var hasCenteredOnUser = false
        var lastRecenterToken = 0
    }
}
