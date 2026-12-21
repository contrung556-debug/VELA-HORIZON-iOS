import SwiftUI
import MapLibre
import CoreLocation

struct VelaMapView: UIViewRepresentable {
    var coordinate: CLLocationCoordinate2D?
    var destination: CLLocationCoordinate2D?
    var routeCoordinates: [CLLocationCoordinate2D] = []
    var recenterToken: Int = 0
    var onMapReady: ((MLNMapView) -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> MLNMapView {
        let map = MLNMapView(frame: .zero, styleURL: URL(string: "https://tiles.openfreemap.org/styles/liberty"))
        map.logoView.isHidden = true
        map.attributionButton.isHidden = false
        map.showsUserLocation = true
        map.userTrackingMode = .none
        map.delegate = context.coordinator
        map.setCenter(CLLocationCoordinate2D(latitude: 16.4637, longitude: 107.5909), zoomLevel: 12, animated: false)
        onMapReady?(map)
        return map
    }

    func updateUIView(_ map: MLNMapView, context: Context) {
        if let coordinate {
            let shouldCenter = !context.coordinator.hasCenteredOnUser || context.coordinator.lastRecenterToken != recenterToken
            if shouldCenter {
                map.setCenter(coordinate, zoomLevel: 16, animated: true)
                context.coordinator.hasCenteredOnUser = true
                context.coordinator.lastRecenterToken = recenterToken
            }
        }

        if context.coordinator.lastDestination?.latitude != destination?.latitude ||
            context.coordinator.lastDestination?.longitude != destination?.longitude {
            if let old = context.coordinator.destinationAnnotation { map.removeAnnotation(old) }
            context.coordinator.destinationAnnotation = nil
            if let destination {
                let annotation = MLNPointAnnotation()
                annotation.coordinate = destination
                annotation.title = "Điểm đến"
                map.addAnnotation(annotation)
                context.coordinator.destinationAnnotation = annotation
                map.setCenter(destination, zoomLevel: 15, animated: true)
            }
            context.coordinator.lastDestination = destination
        }

        let oldCoordinates = context.coordinator.lastRouteCoordinates
        if oldCoordinates.count != routeCoordinates.count ||
            zip(oldCoordinates, routeCoordinates).contains(where: { $0.latitude != $1.latitude || $0.longitude != $1.longitude }) {
            if let old = context.coordinator.routeOverlay { map.removeOverlay(old) }
            context.coordinator.routeOverlay = nil
            if routeCoordinates.count > 1 {
                let overlay = MLNPolyline(coordinates: routeCoordinates, count: UInt(routeCoordinates.count))
                map.addOverlay(overlay)
                context.coordinator.routeOverlay = overlay
                let bounds = overlay.overlayBounds
                map.setVisibleCoordinateBounds(bounds, edgePadding: UIEdgeInsets(top: 90, left: 35, bottom: 180, right: 35), animated: true)
            }
            context.coordinator.lastRouteCoordinates = routeCoordinates
        }
    }

    final class Coordinator: NSObject, MLNMapViewDelegate {
        var hasCenteredOnUser = false
        var lastRecenterToken = 0
        var lastDestination: CLLocationCoordinate2D?
        var destinationAnnotation: MLNPointAnnotation?
        var lastRouteCoordinates: [CLLocationCoordinate2D] = []
        var routeOverlay: MLNPolyline?

        func mapView(_ mapView: MLNMapView, lineWidthFor polyline: MLNPolyline) -> CGFloat { 6 }
        func mapView(_ mapView: MLNMapView, strokeColorForShape shape: MLNShape) -> UIColor { UIColor(red: 0.05, green: 0.83, blue: 0.96, alpha: 1) }
        func mapView(_ mapView: MLNMapView, alphaForShapeAnnotation annotation: MLNShape) -> CGFloat { 0.95 }
    }
}
