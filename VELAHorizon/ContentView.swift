import SwiftUI
import MapLibre
import CoreLocation

struct ContentView: View {
    @StateObject private var location = LocationManager()
    @StateObject private var routing = RoutingService()
    @State private var mapView: MLNMapView?
    @State private var showSearch = false
    @State private var recenterToken = 0
    @State private var destination: CLLocationCoordinate2D?
    @State private var destinationName: String?
    @State private var voiceGuide = VelaVoiceGuide()

    private let cyan = Color(red: 0.05, green: 0.83, blue: 0.96)
    private let panel = Color(red: 0.025, green: 0.075, blue: 0.16)

    var body: some View {
        ZStack {
            Color(red: 0.008, green: 0.025, blue: 0.065).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                ZStack(alignment: .top) {
                    VelaMapView(coordinate: location.coordinate, destination: destination,
                                routeCoordinates: routing.route?.coordinates ?? [], recenterToken: recenterToken) { map in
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
                        .padding(12).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                        Spacer()
                        if let route = routing.route {
                            routeSummary(route)
                        }
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(destinationName == nil ? "VỊ TRÍ HIỆN TẠI" : "ĐIỂM ĐẾN ĐÃ CHỌN")
                                    .font(.caption2.bold()).foregroundStyle(cyan)
                                Text(destinationName ?? coordinateText)
                                    .font(.system(.footnote, design: .rounded).monospacedDigit()).foregroundStyle(.white).lineLimit(2)
                                if let error = routing.errorMessage {
                                    Text(error).font(.caption2).foregroundStyle(.orange)
                                } else if let error = location.locationError {
                                    Text(error).font(.caption2).foregroundStyle(.orange)
                                }
                            }
                            Spacer()
                            Button {
                                location.recenter()
                                recenterToken += 1
                                if let coordinate = location.coordinate { mapView?.setCenter(coordinate, zoomLevel: 16, animated: true) }
                            } label: {
                                Image(systemName: "location.north.fill").font(.title3.bold()).foregroundStyle(.black)
                                    .frame(width: 52, height: 52).background(cyan, in: Circle())
                            }
                            .accessibilityLabel("Về vị trí hiện tại")
                        }
                        .padding(14).background(panel.opacity(0.94), in: RoundedRectangle(cornerRadius: 18))
                    }
                    .padding(14)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22)).padding(.horizontal, 10)
                bottomPanel
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { location.requestPermissionAndStart() }
        .onChange(of: destination?.latitude) { _ in routing.clear() }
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
                Text(location.speedKilometersPerHour.map { "\(Int($0)) km/h" } ?? "-- km/h")
                    .font(.system(.title3, design: .rounded).bold()).monospacedDigit()
                Text("TỐC ĐỘ GPS").font(.system(size: 8, weight: .bold)).foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
    }

    private var bottomPanel: some View {
        VStack(spacing: 8) {
            if let route = routing.route, !route.steps.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.turn.up.right").foregroundStyle(cyan)
                    Text(route.steps.first?.instruction ?? "Bắt đầu di chuyển").font(.caption.bold()).foregroundStyle(.white).lineLimit(2)
                    Spacer()
                    Button { voiceGuide.speak(route.steps.first?.instruction ?? "Bắt đầu di chuyển") } label: {
                        Image(systemName: "speaker.wave.2.fill").foregroundStyle(cyan).padding(8)
                    }
                }
                .padding(10).background(panel, in: RoundedRectangle(cornerRadius: 12))
            }
            HStack(spacing: 10) {
                actionButton("magnifyingglass", title: "Tìm kiếm") { showSearch = true }
                if destination != nil {
                    actionButton("arrow.triangle.turn.up.right.diamond.fill", title: routing.isLoading ? "Đang tìm…" : "Dẫn đường") {
                        Task {
                            guard let from = location.coordinate, let to = destination else { return }
                            await routing.calculate(from: from, to: to)
                            if let first = routing.route?.steps.first { voiceGuide.speak(first.instruction) }
                        }
                    }
                    .disabled(routing.isLoading)
                }
                actionButton("xmark.circle", title: "Xóa tuyến") {
                    routing.clear()
                    destination = nil
                    destinationName = nil
                    voiceGuide.stop()
                }
                actionButton("location.north", title: "Vị trí") {
                    location.recenter()
                    recenterToken += 1
                }
            }
        }
        .padding(12)
    }

    private func routeSummary(_ route: VelaRouteResult) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(String(format: "%.1f km", route.distance / 1000)).font(.title3.bold()).foregroundStyle(.white)
                Text("QUÃNG ĐƯỜNG").font(.system(size: 8, weight: .bold)).foregroundStyle(cyan)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(durationText(route.duration)).font(.title3.bold()).foregroundStyle(.white)
                Text("THỜI GIAN ƯỚC TÍNH").font(.system(size: 8, weight: .bold)).foregroundStyle(cyan)
            }
            Spacer()
            Text("\(route.steps.count) chặng").font(.caption.bold()).foregroundStyle(.white.opacity(0.8))
        }
        .padding(14).background(panel.opacity(0.95), in: RoundedRectangle(cornerRadius: 16))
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

    private func durationText(_ seconds: Double) -> String {
        let minutes = Int(seconds / 60)
        return minutes >= 60 ? "\(minutes / 60) giờ \(minutes % 60) phút" : "\(max(1, minutes)) phút"
    }

    private var coordinateText: String {
        guard let c = location.coordinate else { return "Đang chờ tín hiệu GPS…" }
        return String(format: "%.5f, %.5f", c.latitude, c.longitude)
    }
}
