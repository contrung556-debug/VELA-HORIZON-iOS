import Foundation
import Combine
import CoreLocation

struct VelaRouteStep: Identifiable, Decodable {
    var id: Int { index }
    let index: Int
    let instruction: String
    let distance: Double
    let duration: Double
}

struct VelaRouteResult {
    let coordinates: [CLLocationCoordinate2D]
    let distance: Double
    let duration: Double
    let steps: [VelaRouteStep]
}

@MainActor
final class RoutingService: ObservableObject {
    @Published private(set) var route: VelaRouteResult?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private struct Response: Decodable {
        struct Route: Decodable {
            struct Geometry: Decodable { let coordinates: [[Double]] }
            struct Leg: Decodable { let steps: [Step] }
            struct Step: Decodable {
                struct Maneuver: Decodable {
                    let type: String
                    let modifier: String?
                    let instruction: String?
                }
                let distance: Double
                let duration: Double
                let name: String
                let maneuver: Maneuver
            }
            let geometry: Geometry
            let distance: Double
            let duration: Double
            let legs: [Leg]
        }
        let routes: [Route]
        let code: String
    }

    func calculate(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let pair = "\(origin.longitude),\(origin.latitude);\(destination.longitude),\(destination.latitude)"
            var components = URLComponents(string: "https://router.project-osrm.org/route/v1/driving/\(pair)")
            components?.queryItems = [
                URLQueryItem(name: "overview", value: "full"),
                URLQueryItem(name: "geometries", value: "geojson"),
                URLQueryItem(name: "steps", value: "true"),
                URLQueryItem(name: "language", value: "vi")
            ]
            guard let url = components?.url else { throw URLError(.badURL) }
            var request = URLRequest(url: url)
            request.setValue("VELA-HORIZON-iOS/1.0", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let decoded = try JSONDecoder().decode(Response.self, from: data)
            guard decoded.code == "Ok", let first = decoded.routes.first else {
                throw NSError(domain: "VELARouting", code: 1, userInfo: [NSLocalizedDescriptionKey: "Không tìm thấy tuyến đường phù hợp."])
            }
            let coordinates = first.geometry.coordinates.compactMap { pair -> CLLocationCoordinate2D? in
                guard pair.count >= 2 else { return nil }
                return CLLocationCoordinate2D(latitude: pair[1], longitude: pair[0])
            }
            let steps = first.legs.flatMap(\.steps).enumerated().map { index, step in
                VelaRouteStep(index: index, instruction: Self.instruction(for: step.maneuver, road: step.name), distance: step.distance, duration: step.duration)
            }
            route = VelaRouteResult(coordinates: coordinates, distance: first.distance, duration: first.duration, steps: steps)
        } catch {
            errorMessage = "Chưa lấy được tuyến đường. Hãy kiểm tra mạng và thử lại."
            route = nil
        }
    }

    func clear() { route = nil; errorMessage = nil }

    private static func instruction(for maneuver: Response.Route.Step.Maneuver, road: String) -> String {
        let modifier = maneuver.modifier ?? ""
        let action: String
        switch maneuver.type {
        case "depart": action = "Bắt đầu di chuyển"
        case "arrive": action = "Bạn đã đến điểm đến"
        case "turn":
            let directions = ["left": "rẽ trái", "right": "rẽ phải", "slight left": "chếch trái", "slight right": "chếch phải", "sharp left": "rẽ trái gấp", "sharp right": "rẽ phải gấp", "uturn": "quay đầu"]
            action = directions[modifier] ?? "tiếp tục"
        case "new name", "continue": action = "Tiếp tục đi thẳng"
        case "roundabout", "rotary": action = "Đi vào vòng xuyến"
        case "merge": action = "Nhập vào làn đường"
        case "fork": action = "Đi theo nhánh đường"
        case "end of road": action = "Đến cuối đường"
        default: action = "Tiếp tục di chuyển"
        }
        return road.isEmpty ? action : "\(action) vào \(road)"
    }
}
