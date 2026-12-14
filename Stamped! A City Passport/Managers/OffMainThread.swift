//
//  OffMainThread.swift
//  Stamped! A City Passport
//
//  Work that used to run on the main thread while a city or landmark page opened, moved off it
//  so scrolling and the page transition don't stall (most of all on older iPhones).
//  Built by the iPhone/iPad/Mac app and the Vision Pro app (listed in project.pbxproj for Tally-AVP).
//

import Foundation
import MapKit

/// Apple Maps place search, started off the main thread. `MKLocalSearch.start()` does its
/// setup on the thread that calls it: about 170 ms on the main thread for the first search
/// (MapKit's search traits), which froze a landmark page as it opened.
enum MapSearch {
    @concurrent nonisolated static func mapItems(for request: MKLocalSearch.Request) async -> [MKMapItem]? {
        try? await search(request)
    }

    /// The same, throwing MapKit's error
    @concurrent nonisolated static func search(_ request: MKLocalSearch.Request) async throws -> [MKMapItem] {
        try await MKLocalSearch(request: request).start().mapItems
    }
}

/// JSON decoding off the main thread, for API responses with many entries (events, venues)
enum BackgroundJSON {
    @concurrent nonisolated static func decode<T: Decodable & Sendable>(_ type: T.Type, from data: Data) async throws -> T {
        try JSONDecoder().decode(type, from: data)
    }
}
