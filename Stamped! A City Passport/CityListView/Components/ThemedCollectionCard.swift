//
//  ThemedCollectionCard.swift
//  Stamped! A City Passport
//
//  Themed sets of landmarks on the home screen: buildings seen in films and TV,
//  and stadiums and arenas, in one row with Cross the Bridge.
//  Both come from Resources/ThemedCollections.json, keyed by landmark id, so pin
//  fixes in BuildingRegistry.json carry through without touching this file.
//

import SwiftUI

// MARK: - Data

struct ThemedCollection: Decodable, Identifiable {
    struct Item: Decodable {
        /// A landmark id from BuildingRegistry.json
        let landmark: String
        /// Why it's in the set: the film, the team, the event
        let note: String
        /// Where the fact was checked (Wikipedia pages); not shown
        let sources: [String]
    }

    struct LandmarkSet: Decodable, Identifiable {
        let id: String
        let title: String
        let items: [Item]

        /// The title in the visitor's language (Localizable.strings), English if there's none
        var localizedTitle: String { NSLocalizedString(title, comment: "Themed set title") }
    }

    let id: String
    let prompt: String
    let subtitle: String
    let symbol: String
    let sets: [LandmarkSet]

    static let all: [ThemedCollection] = {
        struct File: Decodable { let themes: [ThemedCollection] }
        guard let url = Bundle.main.url(forResource: "ThemedCollections", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        return file.themes
    }()
}

/// A set's landmark with its own city, for opening its page and showing its name
struct ThemedLandmark: Identifiable {
    let building: Building
    let city: CityLocation.City
    let note: String
    var id: String { building.id }

    private static let index: [String: (Building, CityLocation.City)] = {
        var index: [String: (Building, CityLocation.City)] = [:]
        for (city, buildings) in BuildingRegistry.data {
            for building in buildings { index[building.id] = (building, city) }
        }
        return index
    }()

    /// The set's landmarks, in the file's order. An id the registry doesn't have is skipped.
    static func landmarks(in set: ThemedCollection.LandmarkSet) -> [ThemedLandmark] {
        set.items.compactMap { item in
            index[item.landmark].map { ThemedLandmark(building: $0.0, city: $0.1,
                                                  note: NSLocalizedString(item.note, comment: "Why a landmark is in a themed set")) }
        }
    }
}

// MARK: - Home row

/// The bridges, then the film and sports sets, as small tiles in one sideways row.
/// Each tile is an icon, a name and a progress bar; the counts are in the sheet it opens.
struct HomeCollectionsRow: View {
    var isHighContrast = false
    /// Space above the row
    var topGap: CGFloat = 0
    let onOpenBridges: () -> Void
    let onSelectSet: (ThemedCollection.LandmarkSet) -> Void

    @ObservedObject private var progress = GlobalProgressManager.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private struct ThemedTile: Identifiable {
        let landmarkSet: ThemedCollection.LandmarkSet
        let symbol: String
        var id: String { landmarkSet.id }
    }

    /// One set from each theme in turn (film, sport, film, sport), so both show without scrolling far
    private static let tiles: [ThemedTile] = {
        let themes = ThemedCollection.all
        let longest = themes.map(\.sets.count).max() ?? 0
        return (0..<longest).flatMap { index in
            themes.compactMap { theme in
                theme.sets.indices.contains(index) ? ThemedTile(landmarkSet: theme.sets[index], symbol: theme.symbol) : nil
            }
        }
    }()

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DS.Space.m) {
                bridgesTile
                ForEach(Self.tiles) { item in
                    setTile(item)
                }
            }
        }
        #if os(visionOS)
        .padding(.horizontal, DS.Space.m)
        #endif
        .padding(.top, topGap)
    }

    private var bridgesTile: some View {
        let total = CrossableBridge.all.count
        let crossed = CrossableBridge.all.filter { progress.hasCrossedBridge($0.id) }.count
        return tile(title: Text("Cross the Bridge"), symbol: "car.side.fill", done: crossed, total: total,
                    value: String(localized: "\(crossed) of \(total) bridges crossed"), action: onOpenBridges)
    }

    private func setTile(_ item: ThemedTile) -> some View {
        let landmarks = ThemedLandmark.landmarks(in: item.landmarkSet)
        let stamped = landmarks.filter { progress.isVisited($0.id) }.count
        return tile(title: Text(verbatim: item.landmarkSet.localizedTitle), symbol: item.symbol,
                    done: stamped, total: landmarks.count,
                    value: String(localized: "\(stamped) of \(landmarks.count) stamped")) { onSelectSet(item.landmarkSet) }
    }

    private func tile(title: Text, symbol: String, done: Int, total: Int, value: String,
                      action: @escaping () -> Void) -> some View {
        // A tap gesture, not a Button: every Button in a List row fires on any tap in the row
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Image(systemName: symbol)
                .font(.subheadline)
                .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                // Same height for every symbol, so the names and bars line up across tiles
                .frame(height: DS.Space.gutter)
                .accessibilityHidden(true)
            title
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2, reservesSpace: true)
            ProgressView(value: Double(done), total: Double(max(total, 1)))
                .tint(isHighContrast ? .primary : DS.Palette.accent)
        }
        // Wider at accessibility sizes, so the names aren't cut off
        .frame(width: dynamicTypeSize.isAccessibilitySize ? DS.Size.s240 : DS.Size.s124, alignment: .leading)
        .dsCard(padding: DS.Space.m, isHighContrast: isHighContrast)
        .contentShape(Rectangle())
        .hoverEffect(.lift)
        .onTapGesture { action() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(value)
        .accessibilityAction { action() }
    }
}

// MARK: - A set's landmarks

struct ThemedSetSheet: View {
    let set: ThemedCollection.LandmarkSet
    var isHighContrast = false

    @ObservedObject private var progress = GlobalProgressManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let landmarks = ThemedLandmark.landmarks(in: set)
        let stamped = landmarks.filter { progress.isVisited($0.id) }.count
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.m) {
                    Text(String(localized: "\(stamped) of \(landmarks.count) stamped"))
                        .font(.subheadline)
                        .foregroundStyle(isHighContrast ? .primary : .secondary)
                    // Same rows as an architect's page: stamp state, name, city, and here the reason
                    VStack(spacing: isHighContrast ? DS.Space.m : DS.Space.none) {
                        ForEach(landmarks) { landmark in
                            NavigationLink(destination: ArchitectLandmarkDetail(building: landmark.building,
                                                                                city: landmark.city)) {
                                ArchitectLandmarkRow(building: landmark.building,
                                                     cityName: landmark.city.displayName,
                                                     isVisited: progress.isVisited(landmark.id),
                                                     isHighContrast: isHighContrast,
                                                     detail: landmark.note)
                            }
                            .buttonStyle(.plain)
                            .hoverEffect(.highlight)

                            if !isHighContrast && landmark.id != landmarks.last?.id {
                                Divider().padding(.leading, DS.Space.rowIndent)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .dsCard(padding: isHighContrast ? DS.Space.m : 0, isHighContrast: isHighContrast)
                }
                .padding(DS.Space.page)
            }
            .background(DS.Palette.pageBackground)
            .navigationTitle(Text(verbatim: set.localizedTitle))
            #if !os(macOS)
            // Inline: a large title cut off "Only Murders in the Building"
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                AppToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: DS.Size.s440, minHeight: DS.Size.s520)
        #endif
    }
}
