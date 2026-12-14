//
//  LandmarkOfDaySchedule.swift
//  Stamped! A City Passport
//
//  The "Landmark of the day" widget's schedule, shared by the app and the widget
//  (the widget target compiles this file too; see the project's membership exceptions).
//  The app writes the next 30 days, each a landmark with a bundled Then & Now photo,
//  with small thumbnails, into the App Group container; the widget only reads it.
//

import Foundation

nonisolated struct LandmarkOfDay: Codable, Hashable {
    /// The local day it's shown, "2026-12-14"
    let day: String
    let buildingID: String
    let name: String
    let cityName: String
    /// "ca. 1920" or "1912", from the archive's caption
    let thenYear: String?
    /// The archive's credit, which must stay with its photo
    let credit: String
    /// The thumbnail's file name in `LandmarkOfDayStore.folder`
    let thumbnail: String

    /// Opens this landmark in the app (`WebLinkRouter.landmark(from:)`)
    var url: URL? { LandmarkOfDayStore.landmarkURL(buildingID: buildingID) }
}

nonisolated struct LandmarkOfDaySchedule: Codable {
    /// The app's language when it was written, so a change of language writes it again
    let language: String
    let days: [LandmarkOfDay]
}

nonisolated enum LandmarkOfDayStore {
    static let appGroup = "group.stamped.passport"
    static let widgetKind = "LandmarkOfDayWidget"
    /// How many days the app prepares at a time
    static let daysAhead = 30

    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent("LandmarkOfDay", isDirectory: true)
    }

    static var scheduleURL: URL? { folder?.appendingPathComponent("schedule.json") }

    static func landmarkURL(buildingID: String) -> URL? {
        var components = URLComponents()
        components.scheme = "stamped"
        components.host = "landmark"
        components.path = "/" + buildingID
        return components.url
    }

    static func load() -> LandmarkOfDaySchedule? {
        guard let url = scheduleURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LandmarkOfDaySchedule.self, from: data)
    }

    /// "2026-12-14" for the local day `date` falls in
    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Days since 1 January 2026, counted in local days
    static func dayNumber(_ date: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? .distantPast
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: start),
                                       to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// Which of `count` landmarks a day shows. Stepping by a large prime walks the whole list
    /// before repeating, and moves to a different city from one day to the next.
    static func pickIndex(dayNumber: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        let step = 7919 % count == 0 ? 1 : 7919
        return ((dayNumber % count + count) % count * step) % count
    }

    /// The day's landmark, or the latest one before it when the schedule has run out
    static func entry(for date: Date, in days: [LandmarkOfDay]) -> LandmarkOfDay? {
        let key = dayKey(date)
        return days.first { $0.day == key } ?? days.last { $0.day < key } ?? days.first
    }
}
