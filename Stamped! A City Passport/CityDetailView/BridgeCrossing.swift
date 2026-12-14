//
//  BridgeCrossing.swift
//  Stamped! A City Passport
//
//  "Cross the Bridge": a driver's-eye glide across a bridge on the 3D map.
//  Each bridge's route comes from OpenStreetMap (Resources/BridgeCrossings.json,
//  landmark id → [startLat, startLon, endLat, endLon]). A bridge that curves
//  lists more points along its deck, in order: [lat, lon, lat, lon, lat, lon, …].
//

import CoreLocation
import MapKit
import SwiftUI

struct BridgeCrossing {
    /// Points along the deck, near end to far end (always at least two)
    let path: [CLLocationCoordinate2D]
    var start: CLLocationCoordinate2D { path[0] }
    var end: CLLocationCoordinate2D { path[path.count - 1] }

    /// Low and tilted almost to the horizon, so it feels like being on the deck
    static let cameraDistance: Double = 420
    static let cameraPitch: Double = 76

    private static let all: [String: BridgeCrossing] = {
        guard let url = Bundle.main.url(forResource: "BridgeCrossings", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([String: [Double]].self, from: data) else { return [:] }
        return raw.compactMapValues { v in
            guard v.count >= 4, v.count.isMultiple(of: 2) else { return nil }
            return BridgeCrossing(path: stride(from: 0, to: v.count, by: 2).map {
                .init(latitude: v[$0], longitude: v[$0 + 1])
            })
        }
    }()

    static func crossing(for buildingID: String) -> BridgeCrossing? { all[buildingID] }

    /// Landmark ids of every bridge that can be crossed (the Bridges list and its badge)
    static var bridgeIDs: Set<String> { Set(all.keys) }

    /// Length of the deck in metres
    var length: Double {
        zip(path, path.dropFirst()).reduce(0) { $0 + Self.distance($1.0, $1.1) }
    }

    /// Compass direction from the near end to the far end, in degrees
    var heading: Double { Self.bearing(start, end) }

    private static func distance(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        CLLocation(latitude: a.latitude, longitude: a.longitude)
            .distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude))
    }

    private static func bearing(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let lat1 = a.latitude * .pi / 180, lat2 = b.latitude * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Seconds for the glide: a steady pace the map tiles can keep up with,
    /// at least 10 s and at most 50 s, so even a long bridge fits in a Short.
    var duration: Double { min(max(length / 60, 10), 50) }

    /// The point `metres` along the deck. Before the near end or past the far
    /// end it carries on in a straight line.
    private func point(at metres: Double) -> CLLocationCoordinate2D {
        var remaining = metres
        var i = 0
        while i < path.count - 2 {
            let segment = Self.distance(path[i], path[i + 1])
            guard remaining > segment else { break }
            remaining -= segment
            i += 1
        }
        let a = path[i], b = path[i + 1]
        let f = remaining / max(Self.distance(a, b), 1)
        return .init(latitude: a.latitude + (b.latitude - a.latitude) * f,
                     longitude: a.longitude + (b.longitude - a.longitude) * f)
    }

    /// The camera looks at a point ahead of where it sits, so the view starts on the
    /// approach road and finishes just past the far end.
    var startCamera: MapCamera { camera(at: 0) }

    /// The whole bridge from above, first: it loads the map imagery along the
    /// route, so the low glide doesn't outrun the tiles and show a grey grid.
    var overviewCamera: MapCamera {
        let lats = path.map(\.latitude), lons = path.map(\.longitude)
        let mid = CLLocationCoordinate2D(latitude: (lats.min()! + lats.max()!) / 2,
                                         longitude: (lons.min()! + lons.max()!) / 2)
        return MapCamera(centerCoordinate: mid, distance: max(length * 1.8, 1500),
                         heading: heading, pitch: 45)
    }

    var endCamera: MapCamera { camera(at: 1) }

    /// The camera `t` of the way along (0 = start, 1 = end). MapKit drops a single
    /// long camera animation, so the glide is many short steps between these.
    func camera(at t: Double) -> MapCamera {
        // From 60 m in from the near end to 200 m past the far end
        let along = 60 + (length + 140) * t
        // Face along the deck around this spot, so bends turn gradually
        let facing = path.count == 2 ? heading
            : Self.bearing(point(at: along - 150), point(at: along + 150))
        return MapCamera(centerCoordinate: point(at: along), distance: Self.cameraDistance,
                         heading: facing, pitch: Self.cameraPitch)
    }
}
