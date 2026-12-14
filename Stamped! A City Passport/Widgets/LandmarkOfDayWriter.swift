//
//  LandmarkOfDayWriter.swift
//  Stamped! A City Passport
//
//  Writes the "Landmark of the day" widget's next 30 days into the App Group: each day a
//  landmark with a bundled Then & Now photo, picked the same way every time from the
//  bundled data (no network), and a 400-pixel thumbnail of its old photo. Runs at launch
//  and only does work when the schedule is short, stale or in another language.
//

import Foundation
import ImageIO
import UniformTypeIdentifiers
#if canImport(WidgetKit)
import WidgetKit
#endif

enum LandmarkOfDayWriter {
    /// The landmarks the widget can show, in a fixed order: those with a bundled photo
    /// that are in a city or campus the app has
    static func candidates() -> [(building: Building, city: CityLocation.City)] {
        var cityOf: [String: (Building, CityLocation.City)] = [:]
        for (city, buildings) in BuildingRegistry.data {
            for building in buildings { cityOf[building.id] = (building, city) }
        }
        return CampusArchivePhotos.buildingIDs.compactMap { cityOf[$0] }
    }

    /// The day's landmark for `date` (the widget shows the same one all day)
    static func pick(for date: Date, from candidates: [(building: Building, city: CityLocation.City)]) -> (building: Building, city: CityLocation.City)? {
        guard !candidates.isEmpty else { return nil }
        let index = LandmarkOfDayStore.pickIndex(dayNumber: LandmarkOfDayStore.dayNumber(date), count: candidates.count)
        return candidates[index]
    }

    /// Writes the schedule when it doesn't cover the next week or was written in another language
    static func refreshIfNeeded(now: Date = .now) async {
        let language = Locale.preferredLanguages.first ?? "en"
        let weekAhead = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
        if let existing = LandmarkOfDayStore.load(), existing.language == language,
           existing.days.contains(where: { $0.day == LandmarkOfDayStore.dayKey(now) }),
           existing.days.contains(where: { $0.day == LandmarkOfDayStore.dayKey(weekAhead) }) {
            return
        }
        guard let folder = LandmarkOfDayStore.folder, let scheduleURL = LandmarkOfDayStore.scheduleURL else { return }

        // Names and photos are read here; the thumbnails are drawn off the main thread
        let candidates = candidates()
        var plan: [(day: LandmarkOfDay, source: URL)] = []
        for offset in 0..<LandmarkOfDayStore.daysAhead {
            guard let date = Calendar.current.date(byAdding: .day, value: offset, to: now),
                  let picked = pick(for: date, from: candidates),
                  let photo = CampusArchivePhotos.firstPhoto(forBuildingID: picked.building.id) else { continue }
            let day = LandmarkOfDay(day: LandmarkOfDayStore.dayKey(date), buildingID: picked.building.id,
                                    name: picked.building.displayName, cityName: picked.city.displayName,
                                    thenYear: ThenNowCard.year(in: photo.caption), credit: photo.credit,
                                    thumbnail: picked.building.id + ".jpg")
            plan.append((day, photo.url))
        }
        let schedule = LandmarkOfDaySchedule(language: language, days: plan.map(\.day))

        await Task.detached(priority: .utility) {
            Self.write(plan: plan, schedule: schedule, folder: folder, scheduleURL: scheduleURL)
        }.value

        #if canImport(WidgetKit) && !os(visionOS)
        WidgetCenter.shared.reloadTimelines(ofKind: LandmarkOfDayStore.widgetKind)
        #endif
    }

    nonisolated private static func write(plan: [(day: LandmarkOfDay, source: URL)], schedule: LandmarkOfDaySchedule,
                                          folder: URL, scheduleURL: URL) {
        let files = FileManager.default
        try? files.createDirectory(at: folder, withIntermediateDirectories: true)
        let keep = Set(plan.map(\.day.thumbnail) + ["schedule.json"])
        for case let old in (try? files.contentsOfDirectory(atPath: folder.path)) ?? [] where !keep.contains(old) {
            try? files.removeItem(at: folder.appendingPathComponent(old))
        }
        for item in plan {
            let target = folder.appendingPathComponent(item.day.thumbnail)
            if !files.fileExists(atPath: target.path) {
                writeThumbnail(from: item.source, to: target, maxPixels: 400)
            }
        }
        if let data = try? JSONEncoder().encode(schedule) {
            try? data.write(to: scheduleURL, options: .atomic)
        }
    }

    /// A small JPEG of a bundled photo, made with ImageIO so the full photo is never decoded
    nonisolated static func writeThumbnail(from source: URL, to target: URL, maxPixels: Int) {
        guard let input = CGImageSourceCreateWithURL(source as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(input, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: maxPixels,
              ] as CFDictionary),
              let output = CGImageDestinationCreateWithURL(target as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
        else { return }
        CGImageDestinationAddImage(output, image, [kCGImageDestinationLossyCompressionQuality: 0.75] as CFDictionary)
        CGImageDestinationFinalize(output)
    }
}
