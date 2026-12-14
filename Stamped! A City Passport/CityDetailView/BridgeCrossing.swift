//
//  BridgeCrossing.swift
//  Stamped! A City Passport
//
//  "Cross the Bridge": a driver's-eye glide across a bridge on the 3D map.
//  Each bridge's two ends come from OpenStreetMap (Resources/BridgeCrossings.json,
//  landmark id → [startLat, startLon, endLat, endLon]).
//

import CoreLocation
import MapKit
import SwiftUI

struct BridgeCrossing {
    let start: CLLocationCoordinate2D
    let end: CLLocationCoordinate2D

    /// Low and tilted almost to the horizon, so it feels like being on the deck
    static let cameraDistance: Double = 420
    static let cameraPitch: Double = 76

    private static let all: [String: BridgeCrossing] = {
        guard let url = Bundle.main.url(forResource: "BridgeCrossings", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([String: [Double]].self, from: data) else { return [:] }
        return raw.compactMapValues { v in
            guard v.count == 4 else { return nil }
            return BridgeCrossing(start: .init(latitude: v[0], longitude: v[1]),
                                  end: .init(latitude: v[2], longitude: v[3]))
        }
    }()

    static func crossing(for buildingID: String) -> BridgeCrossing? { all[buildingID] }

    /// Landmark ids of every bridge that can be crossed (the Bridges list and its badge)
    static var bridgeIDs: Set<String> { Set(all.keys) }

    /// Length of the deck in metres
    var length: Double {
        CLLocation(latitude: start.latitude, longitude: start.longitude)
            .distance(from: CLLocation(latitude: end.latitude, longitude: end.longitude))
    }

    /// Compass direction from start to end, in degrees
    var heading: Double {
        let lat1 = start.latitude * .pi / 180, lat2 = end.latitude * .pi / 180
        let dLon = (end.longitude - start.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Seconds for the glide: a steady pace the map tiles can keep up with,
    /// at least 10 s and at most 50 s, so even a long bridge fits in a Short.
    var duration: Double { min(max(length / 60, 10), 50) }

    /// A point `metres` past `coordinate` along the bridge's heading
    private func offset(_ coordinate: CLLocationCoordinate2D, by metres: Double) -> CLLocationCoordinate2D {
        let rad = heading * .pi / 180
        let dLat = metres * cos(rad) / 111_000
        let dLon = metres * sin(rad) / (111_000 * cos(coordinate.latitude * .pi / 180))
        return .init(latitude: coordinate.latitude + dLat, longitude: coordinate.longitude + dLon)
    }

    /// The camera looks at a point ahead of where it sits, so the view starts on the
    /// approach road and finishes just past the far end.
    var startCamera: MapCamera { camera(at: 0) }

    /// The whole bridge from above, first: it loads the map imagery along the
    /// route, so the low glide doesn't outrun the tiles and show a grey grid.
    var overviewCamera: MapCamera {
        let mid = CLLocationCoordinate2D(latitude: (start.latitude + end.latitude) / 2,
                                         longitude: (start.longitude + end.longitude) / 2)
        return MapCamera(centerCoordinate: mid, distance: max(length * 1.8, 1500),
                         heading: heading, pitch: 45)
    }

    var endCamera: MapCamera { camera(at: 1) }

    /// The camera `t` of the way along (0 = start, 1 = end). MapKit drops a single
    /// long camera animation, so the glide is many short steps between these.
    func camera(at t: Double) -> MapCamera {
        let a = offset(start, by: 60), b = offset(end, by: 200)
        let center = CLLocationCoordinate2D(latitude: a.latitude + (b.latitude - a.latitude) * t,
                                            longitude: a.longitude + (b.longitude - a.longitude) * t)
        return MapCamera(centerCoordinate: center, distance: Self.cameraDistance,
                         heading: heading, pitch: Self.cameraPitch)
    }
}
