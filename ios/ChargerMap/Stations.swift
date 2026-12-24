import Foundation
import MapKit

/// What the EVStationData API answers. A null means that nobody publishes the value.
struct StationSearch: Decodable {
    let stations: [Station]
    /// Whether more stations match than this page holds.
    let more: Bool
}

struct Station: Decodable, Identifiable {
    let id: String
    let name: String?
    let address: String?
    let lat: Double
    let lon: Double
    let currency: String?
    let plugs: [Plug]
    /// The credit that its licence asks you to show, or "other".
    let source: String

    var label: String { name ?? address ?? id }
    var coordinate: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) }
    /// A station also lists the plugs that the search left out.
    var fastPlugs: [Plug] { plugs.filter { $0.type == "ccs2" && ($0.kw ?? 0) >= 150 } }
}

/// One group for each type, power and price.
struct Plug: Decodable, Hashable {
    let type: String
    let kw: Double?
    /// Per kWh.
    let price: Double?
    /// How many are free right now. Zero is not the same as unknown.
    let available: Int?
    let total: Int
}

/// Calls ev-charging-map.mjs, which keeps the API key. Never ship a key inside an app.
/// This address works in the simulator. For a real iPhone, put the server online and write its address.
struct StationServer {
    var address = URL(string: "http://127.0.0.1:3000/stations")!

    func stations(in region: MKCoordinateRegion) async throws -> StationSearch {
        let (center, span) = (region.center, region.span)
        let bounds = [
            center.longitude - span.longitudeDelta / 2,
            max(-90, center.latitude - span.latitudeDelta / 2),
            center.longitude + span.longitudeDelta / 2,
            min(90, center.latitude + span.latitudeDelta / 2),
        ]
        let bbox = bounds.map { String($0) }.joined(separator: ",")
        let url = address.appending(queryItems: [URLQueryItem(name: "bbox", value: bbox)])
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            let problem = try? JSONDecoder().decode(ServerError.self, from: data)
            throw problem ?? ServerError(error: "Start ev-charging-map.mjs, then search again.")
        }
        return try JSONDecoder().decode(StationSearch.self, from: data)
    }
}

/// The API says what is wrong and how to fix it.
struct ServerError: Decodable, LocalizedError {
    let error: String
    var errorDescription: String? { error }
}
