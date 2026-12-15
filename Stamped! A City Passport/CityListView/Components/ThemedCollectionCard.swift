//
//  ThemedCollectionCard.swift
//  Stamped! A City Passport
//
//  Themed sets of landmarks on the home screen: "Interested in entertainment?"
//  (buildings seen in films and TV) and "Sports fans" (stadiums and arenas).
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

// MARK: - Home card

struct ThemedCollectionCard: View {
    let theme: ThemedCollection
    var isHighContrast = false
    /// Space above the card
    var topGap: CGFloat = 0
    let onSelectSet: (ThemedCollection.LandmarkSet) -> Void

    @ObservedObject private var progress = GlobalProgressManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader(LocalizedStringKey(theme.prompt), systemImage: theme.symbol,
                            isHighContrast: isHighContrast)
            Text(LocalizedStringKey(theme.subtitle))
                .font(.footnote)
                .foregroundStyle(isHighContrast ? .primary : .secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Space.m) {
                    ForEach(theme.sets) { set in
                        tile(for: set)
                    }
                }
            }
        }
        .dsCard(isHighContrast: isHighContrast)
        #if os(visionOS)
        .padding(.horizontal, DS.Space.m)
        #endif
        .padding(.top, topGap)
    }

    private func tile(for set: ThemedCollection.LandmarkSet) -> some View {
        let landmarks = ThemedLandmark.landmarks(in: set)
        let stamped = landmarks.filter { progress.isVisited($0.id) }.count
        let cityCount = Set(landmarks.map(\.city)).count
        let total = max(landmarks.count, 1)
        // A tap gesture, not a Button: every Button in a List row fires on any tap in the row
        return VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(verbatim: set.localizedTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2, reservesSpace: true)
            Text(landmarks.count == 1 ? String(localized: "1 landmark · 1 city")
                 : cityCount == 1 ? String(localized: "\(landmarks.count) landmarks · 1 city")
                 : String(localized: "\(landmarks.count) landmarks · \(cityCount) cities"))
                .font(.caption)
                .foregroundStyle(isHighContrast ? .primary : .secondary)
            ProgressView(value: Double(stamped), total: Double(total))
                .tint(isHighContrast ? .primary : DS.Palette.accent)
                .padding(.top, DS.Space.xs)
        }
        .padding(DS.Space.m)
        .frame(width: 168, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: DS.Radius.small).fill(DS.Palette.insetFill))
        .overlay {
            if isHighContrast {
                RoundedRectangle(cornerRadius: DS.Radius.small).stroke(Color.primary, lineWidth: 1)
            }
        }
        .contentShape(Rectangle())
        #if os(visionOS)
        .hoverEffect()
        #endif
        .onTapGesture { onSelectSet(set) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(String(localized: "\(stamped) of \(landmarks.count) stamped"))
        .accessibilityAction { onSelectSet(set) }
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
        .frame(minWidth: 440, minHeight: 520)
        #endif
    }
}
