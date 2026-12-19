import Foundation
import Combine
import CoreLocation

struct PlaceResult: Decodable, Identifiable {
    let place_id: Int64
    let lat: String
    let lon: String
    let display_name: String
    let name: String?

    var id: Int64 { place_id }
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: Double(lat) ?? 0, longitude: Double(lon) ?? 0)
    }
    var title: String { name?.isEmpty == false ? name! : display_name.components(separatedBy: ",").first ?? display_name }
    var subtitle: String { display_name }
}

@MainActor
final class PlaceSearchService: ObservableObject {
    @Published private(set) var results: [PlaceResult] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    func search(_ rawQuery: String) async {
        let query = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else {
            results = []
            errorMessage = nil
            isLoading = false
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            var components = URLComponents(string: "https://nominatim.openstreetmap.org/search")
            components?.queryItems = [
                URLQueryItem(name: "q", value: query),
                URLQueryItem(name: "format", value: "jsonv2"),
                URLQueryItem(name: "addressdetails", value: "1"),
                URLQueryItem(name: "limit", value: "8"),
                URLQueryItem(name: "countrycodes", value: "vn")
            ]
            guard let url = components?.url else { throw URLError(.badURL) }
            var request = URLRequest(url: url)
            request.setValue("VELA-HORIZON-iOS/1.0 (place search)", forHTTPHeaderField: "User-Agent")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            results = try JSONDecoder().decode([PlaceResult].self, from: data)
            if results.isEmpty { errorMessage = "Không tìm thấy địa điểm phù hợp." }
        } catch is CancellationError {
            return
        } catch {
            errorMessage = "Không thể tìm kiếm lúc này. Kiểm tra kết nối mạng rồi thử lại."
            results = []
        }
    }
}
