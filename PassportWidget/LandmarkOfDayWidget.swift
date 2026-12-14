//
//  LandmarkOfDayWidget.swift
//  PassportWidget
//
//  Landmark of the day: a landmark with a Then & Now photo, its old photo, name, city and
//  year, a new one each day. The app writes the schedule and thumbnails into the App Group
//  (LandmarkOfDayWriter); this only reads them, so it needs no network. Tapping opens the
//  landmark's page. The archive's credit stays with its photo.
//

import WidgetKit
import SwiftUI

struct LandmarkOfDayEntry: TimelineEntry {
    let date: Date
    /// nil before the app has run once
    let landmark: LandmarkOfDay?
    var image: UIImage?
}

struct LandmarkOfDayProvider: TimelineProvider {
    func placeholder(in context: Context) -> LandmarkOfDayEntry {
        LandmarkOfDayEntry(date: .now, landmark: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (LandmarkOfDayEntry) -> Void) {
        let days = LandmarkOfDayStore.load()?.days ?? []
        completion(entry(for: .now, days: days) ?? LandmarkOfDayEntry(date: .now, landmark: context.isPreview ? .sample : nil))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LandmarkOfDayEntry>) -> Void) {
        let days = LandmarkOfDayStore.load()?.days ?? []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        // Today now, then the next few days at midnight; the timeline is asked for again after that
        var entries: [LandmarkOfDayEntry] = []
        if let now = entry(for: .now, days: days) { entries.append(now) }
        for offset in 1...3 {
            if let date = calendar.date(byAdding: .day, value: offset, to: today), let next = entry(for: date, days: days) {
                entries.append(next)
            }
        }
        if entries.isEmpty { entries = [LandmarkOfDayEntry(date: .now, landmark: nil)] }
        let refresh = calendar.date(byAdding: .day, value: entries.count > 1 ? 3 : 1, to: today) ?? .now
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private func entry(for date: Date, days: [LandmarkOfDay]) -> LandmarkOfDayEntry? {
        guard let landmark = LandmarkOfDayStore.entry(for: date, in: days) else { return nil }
        let image = LandmarkOfDayStore.folder
            .map { $0.appendingPathComponent(landmark.thumbnail).path }
            .flatMap(UIImage.init(contentsOfFile:))
        return LandmarkOfDayEntry(date: date, landmark: landmark, image: image)
    }
}

struct LandmarkOfDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: LandmarkOfDayStore.widgetKind, provider: LandmarkOfDayProvider()) { entry in
            LandmarkOfDayView(entry: entry)
                .containerBackground(for: .widget) { Color.black }
        }
        .configurationDisplayName("Landmark of the Day")
        .description("A landmark then and now, a new one every day.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct LandmarkOfDayView: View {
    let entry: LandmarkOfDayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let landmark = entry.landmark {
                if family == .systemMedium {
                    medium(landmark)
                } else {
                    small(landmark)
                }
            } else {
                Text("Open Stamped! to see today's landmark.")
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding()
            }
        }
        .widgetURL(entry.landmark?.url)
    }

    private func small(_ landmark: LandmarkOfDay) -> some View {
        photo
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: .center, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: landmark.name)
                        .font(.system(.subheadline, design: .serif, weight: .bold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Text(verbatim: landmark.cityName)
                        .font(.caption2)
                        .lineLimit(1)
                        .opacity(0.85)
                    Text(verbatim: landmark.credit)
                        .font(.system(size: 7))
                        .lineLimit(1)
                        .opacity(0.65)
                }
                .foregroundStyle(.white)
                .padding(10)
            }
            .overlay(alignment: .topLeading) { badge.padding(8) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilityText(landmark)))
    }

    private func medium(_ landmark: LandmarkOfDay) -> some View {
        HStack(spacing: 0) {
            photo
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .topLeading) { badge.padding(8) }
            VStack(alignment: .leading, spacing: 4) {
                Text("LANDMARK OF THE DAY")
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(1)
                    .foregroundStyle(.orange)
                Text(verbatim: landmark.name)
                    .font(.system(.headline, design: .serif, weight: .bold))
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                Text(verbatim: landmark.cityName)
                    .font(.caption)
                    .lineLimit(1)
                    .opacity(0.8)
                Spacer(minLength: 0)
                Text(verbatim: landmark.credit)
                    .font(.system(size: 8))
                    .lineLimit(2)
                    .opacity(0.6)
            }
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityText(landmark)))
    }

    @ViewBuilder private var photo: some View {
        Color.clear
            .overlay {
                if let image = entry.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "building.columns")
                        .font(.largeTitle)
                        .foregroundStyle(.orange)
                }
            }
            .clipped()
    }

    /// "THEN · 1928" on the old photo
    private var badge: some View {
        let then = String(localized: "Then")
        let label = entry.landmark?.thenYear.map { "\(then) · \($0)" } ?? then
        return Text(verbatim: label.uppercased())
            .font(.system(size: 8, weight: .heavy))
            .tracking(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.black.opacity(0.6), in: Capsule())
    }

    private func accessibilityText(_ landmark: LandmarkOfDay) -> String {
        String(format: String(localized: "Landmark of the day: %1$@, %2$@"), landmark.name, landmark.cityName)
    }
}

extension LandmarkOfDay {
    /// Shown in the widget gallery before the app has written a schedule
    static let sample = LandmarkOfDay(day: "", buildingID: "detroit_guardian", name: "Guardian Building",
                                      cityName: "Detroit", thenYear: "1928",
                                      credit: "Burton Historical Collection, Detroit Public Library",
                                      thumbnail: "")
}
