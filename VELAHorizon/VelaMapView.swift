import SwiftUI
import MapLibre
import CoreLocation

struct VelaMapView: UIViewRepresentable {
    var coordinate: CLLocationCoordinate2D?
    var onMapReady: ((MLNMapView) -> Void)? = nil

    func makeUIView(context: Context) -> MLNMapView {
        let map = MLNMapView(frame: .zero, styleURL: URL(string: "https://tiles.openfreemap.org/styles/liberty"))
        map.logoView.isHidden = true
        map.attributionButton.isHidden = false
        map.showsUserLocation = true
        map.userTrackingMode = .none
        map.setCenter(CLLocationCoordinate2D(latitude: 16.4637, longitude: 107.5909), zoomLevel: 13, animated: false)
        onMapReady?(map)
        return map
    }

    func updateUIView(_ map: MLNMapView, context: Context) {
        if let coordinate {
            map.showsUserLocation = true
        }
    }
}
