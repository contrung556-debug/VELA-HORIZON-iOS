import SwiftUI
import MapLibre
import CoreLocation

struct ContentView: View {
    @StateObject private var location = LocationManager()
    @State private var mapView: MLNMapView?
    @State private var showSearch = false
    @State private var recenterToken = 0
    @State private var destination: CLLocationCoordinate2D?
    @State private var destinationName: String?

    private let cyan = Color(red: 0.05, green: 0.83, blue: 0.96)
    private let panel = Color(red: 0.025, green: 0.075, blue: 0.16)

    var body: some View {
        ZStack {
            Color(red: 0.008, green: 0.025, blue: 0.065).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                ZStack(alignment: .top) {
                    VelaMapView(coordinate: location.coordinate, destination: destination, recenterToken: recenterToken) { map in
                        mapView = map
                    }
                    .ignoresSafeArea(edges: .bottom)
                    VStack {
                        HStack {
                            Label("BẢN ĐỒ TRỰC TIẾP", systemImage: "location.fill")
                                .font(.caption.bold()).foregroundStyle(cyan)
                            Spacer()
                            Text("HORIZON").font(.caption2.bold()).tracking(2).foregroundStyle(.white.opacity(0.65))
                        }
                        .padding(12)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                        Spacer()
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(destinationName == nil ? "VỊ TRÍ HIỆN TẠI" : "ĐIỂM ĐẾN ĐÃ CHỌN")
                                    .font(.caption2.bold()).foregroundStyle(cyan)
                                Text(destinationName ?? coordinateText)
                                    .font(.system(.footnote, design: .rounded).monospacedDigit())
                                    .foregroundStyle(.white).lineLimit(2)
                                if destination != nil {
                                    Button("Xóa điểm đến") {
                                        destination = nil
                                        destinationName = nil
                                    }
                                    .font(.caption).foregroundStyle(cyan)
                                } else if let error = location.locationError {
                                    Text(error).font(.caption2).foregroundStyle(.orange)
                                }
                            }
                            Spacer()
                            Button {
                                location.recenter()
                                recenterToken += 1
                                if let coordinate = location.coordinate {
                                    mapView?.setCenter(coordinate, zoomLevel: 16, animated: true)
                                }
                            } label: {
                                Image(systemName: "location.north.fill").font(.title3.bold())
                                    .foregroundStyle(.black).frame(width: 52, height: 52)
                                    .background(cyan, in: Circle())
                            }
                            .accessibilityLabel("Về vị trí hiện tại")
                        }
                        .padding(14)
                        .background(panel.opacity(0.94), in: RoundedRectangle(cornerRadius: 18))
                    }
                    .padding(14)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .padding(.horizontal, 10)
                bottomPanel
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { location.requestPermissionAndStart() }
        .sheet(isPresented: $showSearch) {
            PlaceSearchView { place in
                destination = place.coordinate
                destinationName = place.title
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(cyan.opacity(0.13)).frame(width: 42, height: 42)
                Image(systemName: "location.north.circle.fill").font(.system(size: 27, weight: .semibold)).foregroundStyle(cyan)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("VELA").font(.system(size: 20, weight: .black, design: .rounded)).tracking(2)
                Text("YOUR ROAD. YOUR FREEDOM.").font(.system(size: 8, weight: .bold)).tracking(1.5).foregroundStyle(cyan)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(location.speedKilometersPerHour.map { "\($0) km/h" } ?? "-- km/h")
                    .font(.system(.title3, design: .rounded).bold()).monospacedDigit()
                Text("TỐC ĐỘ GPS").font(.system(size: 8, weight: .bold)).foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
    }

    private var bottomPanel: some View {
        HStack(spacing: 10) {
            actionButton("magnifyingglass", title: "Tìm kiếm") { showSearch = true }
            actionButton("star", title: "Yêu thích") {}
            actionButton("arrow.down.to.line", title: "Offline") {}
            actionButton("slider.horizontal.3", title: "Cài đặt") {}
        }
        .padding(12)
    }

    private func actionButton(_ icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(cyan)
                Text(title).font(.caption2.weight(.semibold)).foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(panel, in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(cyan.opacity(0.2), lineWidth: 1))
        }
    }

    private var coordinateText: String {
        guard let c = location.coordinate else { return "Đang chờ tín hiệu GPS…" }
        return String(format: "%.5f, %.5f", c.latitude, c.longitude)
    }
}
