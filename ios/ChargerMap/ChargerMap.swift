import MapKit
import SwiftUI

/// Rapid chargers in the part of the world that the map shows.
struct ChargerMap: View {
    @State private var camera = MapCameraPosition.region(.london)
    @State private var region = MKCoordinateRegion.london
    @State private var stations: [Station] = []
    @State private var selectedID: Station.ID?
    @State private var message = ""
    @State private var isSearching = false

    var body: some View {
        Map(position: $camera, selection: $selectedID) {
            ForEach(stations) { station in
                Marker(station.label, systemImage: "bolt.fill", coordinate: station.coordinate)
                    .tag(station.id)
            }
        }
        .onMapCameraChange { region = $0.region }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                Text(message)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                // Each search is one API request. Moving the map costs none.
                Button("Search this area") { Task { await search() } }
                    .buttonStyle(.borderedProminent)
                    .disabled(isSearching)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
        .sheet(item: selected) { station in
            StationDetails(station: station)
                .presentationDetents([.medium])
        }
        .task { await search() }
    }

    private var selected: Binding<Station?> {
        Binding {
            stations.first { $0.id == selectedID }
        } set: {
            selectedID = $0?.id
        }
    }

    private func search() async {
        isSearching = true
        defer { isSearching = false }
        message = "Looking for stations…"
        do {
            let result = try await StationServer().stations(in: region)
            stations = result.stations
            selectedID = nil
            message = result.more
                ? "Showing the fastest \(stations.count). Zoom in and search again."
                : "Stations found: \(stations.count)"
        } catch {
            message = error.localizedDescription
        }
    }
}

struct StationDetails: View {
    let station: Station

    var body: some View {
        List {
            Section(station.label) {
                ForEach(station.fastPlugs, id: \.self) { plug in
                    LabeledContent {
                        Text(plug.status)
                    } label: {
                        Text("CCS2 · \(plug.kw ?? 0, format: .number) kW")
                        if let price = plug.price, let currency = station.currency {
                            Text("\(price, format: .currency(code: currency)) per kWh")
                        }
                    }
                }
            }
            if station.source != "other" {
                Section("Source") { Text(station.source) }
            }
        }
    }
}

extension Plug {
    var status: String {
        guard let available else { return "Status unknown" }
        return "\(available) of \(total) available"
    }
}

extension MKCoordinateRegion {
    static let london = MKCoordinateRegion(
        center: .init(latitude: 51.5, longitude: -0.14),
        span: .init(latitudeDelta: 0.2, longitudeDelta: 0.2)
    )
}

#Preview("Station") {
    StationDetails(
        station: Station(
            id: "gb_1", name: "Example Station", address: nil, lat: 51.5, lon: -0.14, currency: "GBP",
            plugs: [
                Plug(type: "ccs2", kw: 400, price: 0.79, available: 2, total: 8),
                Plug(type: "ccs2", kw: 150, price: nil, available: nil, total: 2),
            ],
            source: "other"
        )
    )
}
