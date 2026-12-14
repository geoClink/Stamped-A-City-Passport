//
//  PassportProgress.swift
//  PassportWidget
//
//  What the widget shows, read from the same App Group UserDefaults that
//  GlobalProgressManager (VisitManager.swift) writes. The app reloads the widget after
//  every save, so a new stamp shows up right away.
//

import Foundation

/// One stamped landmark, with the city it belongs to and when it was stamped.
struct WidgetStamp: Hashable {
    let landmarkName: String
    let cityName: String
    /// Nil for stamps saved before the app started recording dates
    let date: Date?

    /// Opens this stamp's city in the app (WebLinkRouter handles stamped://city/…)
    var cityURL: URL? {
        var components = URLComponents()
        components.scheme = "stamped"
        components.host = "city"
        components.path = "/" + cityName
        return components.url
    }
}

struct PassportProgress {
    let landmarkCount: Int
    let cityCount: Int
    /// The five newest, newest first (the large widget lists them all); only stamps
    /// the widget could match to a city
    let recentStamps: [WidgetStamp]

    var latestStamp: WidgetStamp? { recentStamps.first }

    static let empty = PassportProgress(landmarkCount: 0, cityCount: 0, recentStamps: [])

    /// Made-up data for the widget gallery and previews.
    static let sample = PassportProgress(
        landmarkCount: 42,
        cityCount: 7,
        recentStamps: [
            WidgetStamp(landmarkName: "Willis Tower", cityName: "Chicago", date: .now.addingTimeInterval(-3_600)),
            WidgetStamp(landmarkName: "The Rookery", cityName: "Chicago", date: .now.addingTimeInterval(-90_000)),
            WidgetStamp(landmarkName: "Fenway Park", cityName: "Boston", date: .now.addingTimeInterval(-700_000)),
            WidgetStamp(landmarkName: "Tokyo Tower", cityName: "Tokyo", date: .now.addingTimeInterval(-2_000_000)),
            WidgetStamp(landmarkName: "Gateway Arch", cityName: "St. Louis", date: .now.addingTimeInterval(-2_600_000))
        ]
    )

    // Keys written by GlobalProgressManager
    private static let visitedKey = "GlobalVisitedBuildingsKey"
    private static let visitDatesKey = "GlobalVisitDatesKey"
    /// Landmark ID → [name, city], written by GlobalProgressManager with every save
    private static let landmarksKey = "WidgetStampedLandmarksKey"

    static func load() -> PassportProgress {
        let defaults = UserDefaults(suiteName: "group.stamped.passport") ?? .standard
        let visitedIDs = (defaults.array(forKey: visitedKey) as? [String]) ?? []
        let timestamps = (defaults.dictionary(forKey: visitDatesKey) as? [String: Double]) ?? [:]

        // Landmark IDs don't say which city they're in; the app saves name and city for each
        let landmarks = (defaults.dictionary(forKey: landmarksKey) as? [String: [String]]) ?? [:]
        let stamps = visitedIDs.compactMap { id -> WidgetStamp? in
            guard let landmark = landmarks[id], landmark.count == 2 else { return nil }
            return WidgetStamp(
                landmarkName: landmark[0],
                cityName: landmark[1],
                date: timestamps[id].map { Date(timeIntervalSince1970: $0) }
            )
        }

        // Newest first; undated (older) stamps go last, by name so the order stays put
        let sorted = stamps.sorted { first, second in
            switch (first.date, second.date) {
            case let (firstDate?, secondDate?): return firstDate > secondDate
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): return first.landmarkName < second.landmarkName
            }
        }

        return PassportProgress(
            landmarkCount: visitedIDs.count,
            cityCount: Set(stamps.map(\.cityName)).count,
            recentStamps: Array(sorted.prefix(5))
        )
    }
}
