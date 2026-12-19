import SwiftUI
import CoreLocation

struct PlaceSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var service = PlaceSearchService()
    @State private var query = ""
    let onSelect: (PlaceResult) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.cyan)
                    TextField("Tìm địa điểm tại Việt Nam…", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .onSubmit { Task { await service.search(query) } }
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(14)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .padding()

                if service.isLoading {
                    ProgressView("Đang tìm địa điểm…").tint(.cyan).padding()
                }

                if let error = service.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.secondary).padding()
                }

                List(service.results) { place in
                    Button {
                        onSelect(place)
                        dismiss()
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.title2).foregroundStyle(.cyan)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(place.title).font(.body.weight(.semibold)).foregroundStyle(.white)
                                Text(place.subtitle).font(.caption).foregroundStyle(.white.opacity(0.6)).lineLimit(2)
                            }
                        }
                        .padding(.vertical, 5)
                    }
                    .listRowBackground(Color.white.opacity(0.045))
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .overlay {
                    if query.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "map").font(.largeTitle).foregroundStyle(.cyan)
                            Text("Tìm điểm đến").font(.headline)
                            Text("Nhập tên đường, địa chỉ, địa danh hoặc điểm du lịch ở Việt Nam.")
                                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }
                        .padding(24)
                    }
                }
            }
            .background(Color(red: 0.008, green: 0.025, blue: 0.065))
            .navigationTitle("Tìm kiếm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
            .task(id: query) {
                guard query.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 else { return }
                do { try await Task.sleep(for: .milliseconds(700)) } catch { return }
                await service.search(query)
            }
        }
        .preferredColorScheme(.dark)
    }
}
