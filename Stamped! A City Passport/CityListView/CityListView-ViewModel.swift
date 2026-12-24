//
//  File.swift
//  Stamped!
//
//  Created by George Clinkscales on 1/27/26.
//

import Foundation
import SwiftUI

// MARK: - MODELS

struct MixedSearchResult: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let city: CityLocation.City
    let isLandmark: Bool
    /// Set for landmark results: tapping one opens that landmark's page, not just its city
    var buildingID: String? = nil
}


// MARK: - VIEW MODEL EXTENSION

/// Everything search can find, lowercased once. Searching used to lowercase (and re-sort)
/// all 1,800+ landmarks on every keystroke, which made typing lag.
private struct SearchIndex {
    struct Place {
        let city: CityLocation.City
        let subtitle: String
        let names: [String]        // name, country and nicknames, lowercased
        let exactNames: Set<String> // name and nicknames: an exact match goes first
    }
    struct Landmark {
        let city: CityLocation.City
        let title: String
        let subtitle: String
        let text: [String]          // name and architect, lowercased
        let buildingID: String
    }

    let places: [Place]
    let landmarks: [Landmark]

    static let shared: SearchIndex = {
        var places: [Place] = []
        var landmarks: [Landmark] = []
        for city in CityLocation.City.allCases {
            // The English name, any aliases, and the name in the app's language ("ロンドン")
            let ownNames = ([city.name, city.displayName] + city.searchAliases).map { $0.lowercased() }
            places.append(Place(
                city: city,
                subtitle: city.details.nickname,
                // The country in English and in the app's language, so "Deutschland" finds Berlin too
                names: ownNames + [city.country.rawValue.lowercased(), city.country.localizedName.lowercased()],
                exactNames: Set(ownNames)
            ))
            for building in city.buildings {
                landmarks.append(Landmark(
                    city: city,
                    title: building.displayName,
                    subtitle: building.knownArchitect.map { "Designed by \($0)" } ?? city.displayName,
                    // English and translated names both find it
                    text: [building.name.lowercased(), Self.altSpelling(building.name.lowercased()), building.displayName.lowercased()]
                        + (building.knownArchitect.map { [$0.lowercased()] } ?? []),
                    buildingID: building.id
                ))
            }
        }
        return SearchIndex(places: places, landmarks: landmarks)
    }()

    /// Mackinac is said "Mackinaw" and often typed that way ("Mackinaw bridge")
    private static func altSpelling(_ name: String) -> String {
        name.replacingOccurrences(of: "mackinac", with: "mackinaw")
    }
}

extension CityViewModel {
    func filteredResults(query: String) -> [MixedSearchResult] {
        let lowerQuery = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !lowerQuery.isEmpty else { return [] }
        let index = SearchIndex.shared

        var exact: [MixedSearchResult] = []
        var others: [MixedSearchResult] = []
        var seenTitles: Set<String> = []

        // Cities and campuses: an exact name or nickname ("UGA", "Ole Miss") goes first,
        // ahead of results that only contain the letters ("Portugal" for "uga")
        for place in index.places where place.names.contains(where: { $0.contains(lowerQuery) }) {
            guard seenTitles.insert(place.city.name).inserted else { continue }
            let result = MixedSearchResult(title: place.city.name, subtitle: place.subtitle, city: place.city, isLandmark: false)
            if place.exactNames.contains(lowerQuery) {
                exact.append(result)
            } else {
                others.append(result)
            }
        }
        for landmark in index.landmarks where landmark.text.contains(where: { $0.contains(lowerQuery) }) {
            guard seenTitles.insert(landmark.title).inserted else { continue }
            others.append(MixedSearchResult(title: landmark.title, subtitle: landmark.subtitle, city: landmark.city, isLandmark: true,
                                          buildingID: landmark.buildingID))
        }
        return exact + others
    }
}

// MARK: - CITY LIST VIEW COMPONENTS

extension CityListView {
    
    // MARK: - Logic & Helpers

    var todaysDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: Date()).uppercased()
    }
    
    /// What, why, and one way out: clear the search and see every city again
    var emptySearchContent: some View {
        DSEmptyState(
            title: Text("No Results"),
            message: Text("Try a city, landmark, architect or state."),
            systemImage: "mappin.slash.circle.fill",
            actionTitle: Text("Clear Search"),
            action: { searchText = "" },
            isHighContrast: isHighContrast
        )
        .listRowBackground(Color.clear)
    }
    
    func cityCountrySection(country: CityLocation.Country, cities: [CityLocation.City]) -> some View {
        let isExpanded = Binding {
            expandedCountries[country, default: false]
        } set: { newValue in
            if newValue { DS.Haptics.play(.tap) }
            expandedCountries[country] = newValue
        }
        return citySection(
            cities: cities,
            isExpanded: isExpanded,
            header: CountryHeaderLabel(country: country, isMastered: viewModel.isCountryMastered(country), isHighContrast: isHighContrast)
        )
    }

    /// A conference or country group inside "Campus Architecture": it opens and closes
    /// separately from the same country's cities.
    func campusGroupSection(_ group: CampusGroup) -> some View {
        let isExpanded = Binding {
            expandedCampusGroups[group.id, default: false]
        } set: { newValue in
            if newValue { DS.Haptics.play(.tap) }
            expandedCampusGroups[group.id] = newValue
        }
        let isMastered = viewModel.isCampusGroupMastered(group)
        let header: CountryHeaderLabel
        switch group.kind {
        case .country:
            header = CountryHeaderLabel(title: group.title,
                                        masterBadge: "COUNTRY MASTER", isMastered: isMastered, isHighContrast: isHighContrast)
        case .conference:
            header = CountryHeaderLabel(title: group.title, masterBadge: "CONFERENCE MASTER",
                                        isMastered: isMastered, isHighContrast: isHighContrast)
        }
        return citySection(cities: group.campuses, isExpanded: isExpanded, header: header)
    }

    /// On iPad every group is shown open with a section header; on iPhone it is a disclosure group.
    private func citySection(cities: [CityLocation.City], isExpanded: Binding<Bool>, header: CountryHeaderLabel) -> some View {
        Group {
            if hasRoomForWideLayout {
                Section {
                    ForEach(cities) { city in
                        cityRowWrapper(city: city)
                    }
                } header: {
                    header.padding(.vertical, DS.Space.s)
                }
            } else {
                Section {
                    DisclosureGroup(isExpanded: isExpanded) {
                        ForEach(cities) { city in
                            cityRowWrapper(city: city)
                        }
                    } label: {
                        header
                    }
                }
            }
        }
    }

    func cityRowWrapper(city: CityLocation.City) -> some View {
        ZStack {
            NavigationLink(value: city) { EmptyView() }.opacity(0)
                // Invisible (a tap anywhere on the row opens the city), so VoiceOver skips it too;
                // otherwise it was an extra, unlabeled button at the edge of every city row
                .accessibilityHidden(true)
            CityRow(city: city,
                        isCompleted: viewModel.isCityCompleted(city),
                        isHighContrast: isHighContrast)
        }
        .onTapGesture {
            DS.Haptics.play(.tap)
            selectedCity = city
        }
        // A tap gesture, not a Button, so VoiceOver needs telling that the row opens something.
        // (Stays a gesture: a Button around the hidden NavigationLink could push the city twice;
        // the List's own selection gives the row its keyboard focus and highlight.)
        .accessibilityAddTraits(.isButton)
    }

    /// The top of home: one clear first action. Returning: continue in the last city.
    /// New: pick a first city from the list right below. (2026-12-21: home was too busy;
    /// progress, On This Day and the collections moved to `discoverSection` under the cities.)
    var headerSection: some View {
        HomeEntryCard(lastCity: lastCity, isHighContrast: isHighContrast) { city in
            DS.Haptics.play(.tap)
            openCity(named: city.name)
        }
    }

    /// The city opened last, if it still exists. Before 2.28 nothing saved it, so someone updating
    /// with stamps falls back to the city of their latest stamp instead of "pick your first city".
    var lastCity: CityLocation.City? {
        HomeEntryCard.entryCity(lastCityName: lastCityName,
                                cities: viewModel.allCities,
                                visitedIDs: progressManager.visitedIDs,
                                visitDates: progressManager.visitDates)
    }

    /// Under the city list: progress (once there are stamps), On This Day and the collections
    var discoverSection: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            Text("home.discover")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, DS.Space.l)
            if !CityViewModel.showsWelcomeBanner(stampCount: viewModel.stampCount) {
                ProgressHeaderView(viewModel: viewModel, isHighContrast: isHighContrast) {
                    DS.Haptics.play(.tap)
                    showingPassport = true
                }
                .padding(.top, DS.Space.m)
            }
            // Hidden unless today's events involve one of the app's places
            OnThisDayCard(landmarks: Dictionary(viewModel.allCities.map { ($0.name, $0.buildings.map(\.name)) },
                                                uniquingKeysWith: +),
                          // Stamped's "Minnesota" is Minneapolis; the feed's article is the whole state
                          cities: viewModel.allCities.filter { $0 != .minnesota }.map(\.name),
                          topGap: DS.Space.m,
                          onSelectCity: openCity(named:))
            // Cross the Bridge and the film and sports sets share one row that scrolls sideways
            HomeCollectionsRow(isHighContrast: isHighContrast, topGap: DS.Space.m,
                               onOpenBridges: {
                                   DS.Haptics.play(.tap)
                                   showingBridges = true
                               },
                               onSelectSet: { set in
                                   DS.Haptics.play(.tap)
                                   selectedThemedSet = set
                               })
        }
    }

    var welcomePlaceholder: some View {
        VStack(spacing: DS.Space.xl) {
            ZStack {
                Circle()
                    .fill(isHighContrast ? .secondary : Color.adventureOrange.opacity(DS.Opacity.o10))
                    .frame(width: DS.Size.s120, height: DS.Size.s120)
                Image(systemName: "map.fill")
                    .dsSymbolFont(DS.SymbolSize.hero)
                    .foregroundColor(isHighContrast ? .primary : Color.adventureOrange.opacity(DS.Opacity.o80))
            }
            .accessibilityHidden(true)
            
            VStack(spacing: DS.Space.s) {
                Text("Start Exploring")
                    .font(.title2.bold())
                Text("Select a city from the sidebar to view its landmarks and earn your passport stamp.")
                    .font(.body)
                    .accessibleSecondary(isHighContrast: isHighContrast)
                     .multilineTextAlignment(.center)
                     .padding(.horizontal, DS.Space.hero)
            }
        }
    }

    // MARK: - Toolbars
    
    /// Settings and My Trips. My Journey, Achievements and World Map are inside My Passport.
    @ToolbarContentBuilder
    var sidebarToolbar: some ToolbarContent {
        AppToolbarItem(placement: .navigationBarTrailing) {
            Button {
                DS.Haptics.play(.tap)
                showingMyTrips = true
            } label: {
                // With its name: a suitcase alone doesn't say what it opens.
                // Not a Label: the iPhone's top bar shows only a Label's icon.
                HStack(spacing: DS.Space.s) {
                    Image(systemName: "suitcase.fill")
                        .accessibilityHidden(true)
                    Text("My Trips")
                }
                .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isHighContrast ? Color.primary : Color.adventureOrange)
            .accessibilityHint("Your trips, including New Trip Anywhere")
        }
        AppToolbarItem(placement: .navigationBarLeading) {
            Button {
                DS.Haptics.play(.tap)
                showingSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .foregroundStyle(isHighContrast ? Color.primary : Color.adventureOrange)
        }
        #if os(macOS)
        // The gear alone, without the glass pill Mac toolbars draw around it
        .sharedBackgroundVisibility(.hidden)
        #endif
    }
    
    /// One flag drives two presentations, a sheet (iPhone) and full screen (iPad, regular width).
    /// Each binding only "sees" the flag on its own size class, so only one of them is ever shown.
    /// Used for My Trips and the World Map.
    func presented(_ isShowing: Binding<Bool>, fullScreen: Bool) -> Binding<Bool> {
        Binding(
            get: { isShowing.wrappedValue && (horizontalSizeClass == .regular) == fullScreen },
            set: { isShowing.wrappedValue = $0 }
        )
    }

    var detailToolbar: some ToolbarContent {
        AppToolbarItem(placement: .navigationBarLeading) {
            if hasRoomForWideLayout && columnVisibility == .detailOnly {
                Button {
                    DS.Haptics.play(.tap)
                    withAnimation(DS.Motion.Spring.standard) { columnVisibility = .all }
                } label: {
                    Label("Show Sidebar", systemImage: "sidebar.left")
                }
            }
        }
    }

    // MARK: - Buttons & Overlays

    /// Every stamp in the passport: completed cities plus completed campuses
    private var passportStampCount: Int { viewModel.masteredCount + viewModel.masteredCampusCount }

    var passportFloatingButton: some View {
        Button(action: {
            DS.Haptics.play(.tap)
            showingPassport = true
        }) {
            HStack(spacing: DS.Space.m) {
                Image(systemName: passportStampCount > 0 ? "book.pages.fill" : "book.closed.fill")
                    .accessibilityHidden(true)
                Text("My Passport").fontWeight(.bold)
                Text("\(passportStampCount)")
                    .font(.caption2.bold())
                    .padding(DS.Space.s)
                    .background(isHighContrast ? Color(UIColor.systemBackground) : .white.opacity(DS.Opacity.o20))
                    .foregroundColor(isHighContrast ? .primary : .white)
                    .clipShape(Circle())
                    // Read as the button's value instead of a bare number
                    .accessibilityHidden(true)
            }
            .padding(.vertical, hasRoomForWideLayout ? DS.Space.l : DS.Space.l)
            .padding(.horizontal, hasRoomForWideLayout ? DS.Space.section : DS.Space.xl)
            .background(isHighContrast ? Color.primary : Color.adventureOrange)
            .foregroundColor(isHighContrast ? Color(UIColor.systemBackground) : .white)
            .cornerRadius(isHighContrast ? DS.Radius.tiny : DS.Radius.xl)
            .overlay(
                RoundedRectangle(cornerRadius: isHighContrast ? DS.Radius.tiny : DS.Radius.xl)
                    .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
            )
        }
        .hoverEffect(.lift)
        // The button floats over the list, so at the largest text sizes it would
        // cover half the screen and split "Pass-port". Cap its growth instead;
        // a long press shows it full size in the Large Content Viewer
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityShowsLargeContentViewer()
        .accessibilityValue(Text("\(passportStampCount) stamps"))
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
    }
    @ViewBuilder
    var onboardingOverlay: some View {
        if !hasSeenPassportHint {
            PassportHintOverlayView(
                isHighContrast: isHighContrast,
                hasSeenHint: $hasSeenPassportHint,
                selectedCity: $selectedCity,
                viewModel: viewModel,
                expandedContinents: $expandedContinents,
                expandedCountries: $expandedCountries
            )
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.1)))
        }
    }
    
    private func collapseAll() {
        DS.Haptics.play(.toggle)
        withAnimation(DS.Motion.Spring.r40d80) {
            for key in expandedContinents.keys { expandedContinents[key] = false }
            for key in expandedCountries.keys { expandedCountries[key] = false }
            for key in expandedCampusGroups.keys { expandedCampusGroups[key] = false }
            isCampusSectionExpanded = false
        }
    }
}

// MARK: - SUPPORTING VIEWS

struct CountryHeaderLabel: View {
    let title: String
    let masterBadge: LocalizedStringKey
    let isMastered: Bool
    let isHighContrast: Bool
    @Environment(\.colorScheme) var colorScheme

    init(country: CityLocation.Country, isMastered: Bool, isHighContrast: Bool) {
        self.init(title: country.localizedName.localizedUppercase,
                  masterBadge: "COUNTRY MASTER", isMastered: isMastered, isHighContrast: isHighContrast)
    }

    /// Also used for the conference groups inside "Campus Architecture".
    init(title: String, masterBadge: LocalizedStringKey, isMastered: Bool, isHighContrast: Bool) {
        self.title = title
        self.masterBadge = masterBadge
        self.isMastered = isMastered
        self.isHighContrast = isHighContrast
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            if isMastered {
                // A calm line instead of a shouted "CONGRATULATIONS!"
                Text("All stamped")
                    // A text style, so it grows with Dynamic Type (was a fixed 10 pt)
                    .font(DS.Typography.label)
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
            }
            
            HStack(alignment: .center, spacing: DS.Space.s) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(headerColor)
                
                if isMastered {
                    Image(systemName: "trophy.fill")
                        .font(.caption2)
                        .foregroundColor(isHighContrast ? .primary : Color.adventureOrange)
                        .accessibilityHidden(true) // The master badge below says it
                }
            }
            
            if isMastered {
                Text(masterBadge)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, DS.Space.s)
                    .padding(.vertical, DS.Space.xs)
                    .background(isHighContrast ? Color.primary : Color.adventureOrange.opacity(DS.Opacity.o15))
                    .foregroundColor(isHighContrast ? Color(UIColor.systemBackground) : Color.adventureOrange)
                    .cornerRadius(DS.Radius.tiny)
                    .overlay(
                        RoundedRectangle(cornerRadius: DS.Radius.tiny)
                            .stroke(isHighContrast ? .clear : Color.adventureOrange.opacity(DS.Opacity.o30), lineWidth: 1)
                    )
            }
        }
        .padding(.vertical, DS.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var headerColor: Color {
        // High contrast wins
        if isHighContrast { return .primary }
        // Mastered countries use primary color
        if isMastered { return .primary }
        // In dark mode, system .secondary may be low contrast; use a stronger primary-based color
        if colorScheme == .dark { return Color.primary.opacity(DS.Opacity.o88) }
        // Light mode: use nearly full primary to ensure >=4.5:1 contrast against white backgrounds
        return Color.primary.opacity(DS.Opacity.o95)
    }
}

/// Home's one first action (2026-12-21). Returning visitors get "Continue in <city>" with their
/// progress there; new visitors get a short "pick your first city" line pointing at the list below.
struct HomeEntryCard: View {
    let lastCity: CityLocation.City?
    let isHighContrast: Bool
    let onOpen: (CityLocation.City) -> Void
    @ObservedObject private var progress = GlobalProgressManager.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var accent: Color { isHighContrast ? .primary : Color.adventureOrange }

    /// The city to continue in: the one opened last; else, for someone with stamps, the city of
    /// the latest stamp (or the city with the most stamps when no dates were kept); else none.
    static func entryCity(lastCityName: String,
                          cities: [CityLocation.City],
                          visitedIDs: Set<String>,
                          visitDates: [String: Date]) -> CityLocation.City? {
        if !lastCityName.isEmpty, let city = cities.first(where: { $0.name == lastCityName }) {
            return city
        }
        guard !visitedIDs.isEmpty else { return nil }
        if let latestID = visitDates.filter({ visitedIDs.contains($0.key) }).max(by: { $0.value < $1.value })?.key,
           let city = cities.first(where: { $0.buildings.contains { $0.id == latestID } }) {
            return city
        }
        let counts = cities.map { city in (city, city.buildings.filter { visitedIDs.contains($0.id) }.count) }
        guard let best = counts.max(by: { $0.1 < $1.1 }), best.1 > 0 else { return nil }
        return best.0
    }

    var body: some View {
        if let city = lastCity {
            let stamped = city.buildings.filter { progress.visitedIDs.contains($0.id) }.count
            Button { onOpen(city) } label: {
                HStack(spacing: DS.Space.l) {
                    // At accessibility sizes the words get the whole width: beside the icon and
                    // chevron they became a narrow column running under the passport button
                    if !dynamicTypeSize.isAccessibilitySize {
                        Image(systemName: "arrow.forward.circle.fill")
                            .font(.title2)
                            .foregroundStyle(accent)
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: DS.Space.xxs) {
                        Text("home.continue \(city.displayName)")
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("home.continue.progress \(stamped) \(city.buildings.count)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dsCard(isHighContrast: isHighContrast)
            }
            .buttonStyle(DSCardPressStyle())
            .accessibilityIdentifier("HomeContinue")
        } else {
            ZeroProgressHeader(isHighContrast: isHighContrast)
        }
    }
}

struct ZeroProgressHeader: View {
    let isHighContrast: Bool
    @Environment(\.colorScheme) private var colorScheme
    
    private var accent: Color { isHighContrast ? .primary : Color.adventureOrange }
    private var cardBG: Color {
        isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground
    }

    /// A slim banner, not a full card: new users should see the cities and campuses
    /// right away, not a screen-sized welcome message.
    var body: some View {
        HStack(spacing: DS.Space.l) {
            ZStack {
                Circle()
                    .fill(accent.opacity(isHighContrast ? 0 : DS.Opacity.o10))
                    .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                Image(systemName: "building.columns.fill")
                    .font(.title3)
                    .foregroundColor(accent)
            }
            .accessibilityHidden(true)

            // One line: the cities are right below, so they say the rest.
            // "Stamp", not "badge": achievements can already be unlocked before the first stamp
            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text("home.pickFirst.title")
                    .font(.headline)
                    .foregroundColor(.primary)
                Text("home.pickFirst.message")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(DS.Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .strokeBorder(
                    accent.opacity(isHighContrast ? 1 : DS.Opacity.o40),
                    style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])
                )
        )
        .accessibilityElement(children: .combine)
    }
}

struct ProgressHeaderView: View {
    let viewModel: CityViewModel
    let isHighContrast: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    private var progressRatio: Double {
        guard viewModel.totalCities > 0 else { return 0 }
        return Double(viewModel.masteredCount) / Double(viewModel.totalCities)
    }
    
    private var progressPercentage: Int {
        Int(progressRatio * 100)
    }
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: DS.Space.gutter) {
                // Stacked at accessibility text sizes: beside the percentage, the title was cut off
                let titleLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                titleLayout {
                    VStack(alignment: .leading, spacing: DS.Space.xs) {
                        Text("WORLD EXPLORER")
                            .font(DS.Typography.label)
                            .tracking(1.2)
                            .foregroundColor(isHighContrast ? .primary : Color.adventureOrange)
                            .dsTextFit(lines: 2, scale: 0.7)
                        
                        Text("\(viewModel.masteredCount) of \(viewModel.totalCities) Cities Mastered")
                            .font(.system(.title3, design: .rounded))
                            .fontWeight(.bold)
                            // Takes the height it needs: at the largest sizes it was squeezed to one line and cut off
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                    
                    Text("\(progressPercentage)%")
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                }
                
                VStack(spacing: DS.Space.m) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.secondary.opacity(DS.Opacity.o15))
                            
                            Capsule()
                                .fill(isHighContrast ? Color.primary : Color.adventureOrange)
                                .frame(width: geo.size.width * CGFloat(progressRatio))
                                .shadow(color: (isHighContrast ? Color.clear : Color.adventureOrange.opacity(DS.Opacity.o40)), radius: 6, x: 0, y: 0)
                        }
                    }
                    .frame(height: DS.Size.s12)
                    .accessibilityHidden(true) // The text above already says the progress
                    
                    if progressPercentage < 100 {
                        // Stacked at accessibility text sizes so the city and campus counts don't squeeze
                        let countsLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
                            : AnyLayout(HStackLayout())
                        countsLayout {
                            // Campus stamps count in the passport too, so say so here
                            if viewModel.masteredCampusCount > 0 {
                                Text(viewModel.masteredCampusCount == 1
                                     ? NSLocalizedString("+ 1 campus", comment: "Home progress card: one completed campus next to the city count")
                                     : String(format: NSLocalizedString("+ %d campuses", comment: "Home progress card: completed campuses next to the city count"), viewModel.masteredCampusCount))
                                    .font(.caption2.bold())
                                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                            }
                            // A Spacer would stretch vertically once the counts stack
                            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                            // Landmarks stamped so far, so early progress shows before a whole city is done
                            if viewModel.stampCount > 0 {
                                (Text("Total Stamps") + Text(verbatim: " \(viewModel.stampCount)"))
                                    .font(.caption2.bold())
                                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                            }
                        }
                        // Left-aligned when the counts stack at accessibility sizes
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Label("Global Master achieved", systemImage: "checkmark.seal.fill")
                            .font(.caption2.bold())
                            .foregroundStyle(.green)
                    }
                }
            }
            .dsCard(isHighContrast: isHighContrast)
        }
        .buttonStyle(DSCardPressStyle())
    }
}
struct CityRow: View {
    let city: CityLocation.City
    let isCompleted: Bool
    let isHighContrast: Bool
    @Environment(\.colorScheme) private var colorScheme
    
    @ScaledMetric(relativeTo: .body) private var stampSize: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    var body: some View {
        // At accessibility sizes the code circle sits above the name, so "Montreal"
        // gets the full width instead of breaking as "Mont-real"
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.s))
            : AnyLayout(HStackLayout(spacing: DS.Space.m))
        layout {
            ZStack {
                Circle()
                    .fill(isCompleted ? Color.adventureOrange.opacity(DS.Opacity.o20) : Color.gray.opacity(DS.Opacity.o10))
                
                Text(city.details.airportCode)
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(isCompleted ? (isHighContrast ? .primary : Color.adventureOrange) : (isHighContrast ? .primary : (colorScheme == .dark ? Color.primary.opacity(DS.Opacity.o85) : Color.primary.opacity(DS.Opacity.o95))))
                    .padding(DS.Space.s)
            }
            .frame(minWidth: stampSize, minHeight: stampSize)
            .fixedSize()
            .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(city.displayName)
                    .font(.headline)
                Text(city.details.nickname)
                    .font(.caption)
                    .accessibleSecondary(isHighContrast: isHighContrast)
                    .italic()
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, DS.Space.s)
        .contentShape(Rectangle())
        .hoverEffect(.highlight)
        .accessibilityElement(children: .combine)
        // Two whole phrases, so "Completed" and "Not visited" get translated too
        .accessibilityLabel(isCompleted ? Text("\(city.displayName), Completed") : Text("\(city.displayName), Not visited"))
        .accessibilityHint("Shows architectural details for \(city.displayName)")
    }
}

struct PassportHintOverlayView: View {
    let isHighContrast: Bool
    @Binding var hasSeenHint: Bool
    @Binding var selectedCity: CityLocation.City?
    @ObservedObject var viewModel: CityViewModel
    @Binding var expandedContinents: [CityLocation.Continent: Bool]
    @Binding var expandedCountries: [CityLocation.Country: Bool]
    
    @Environment(\.horizontalSizeClass) private var horizontalClass
    @Environment(\.verticalSizeClass) private var verticalClass
    
    var body: some View {
        GeometryReader { proxy in
            let isVertical = proxy.size.height > proxy.size.width
            let useWideLayout = horizontalClass == .regular && !isVertical
            
            let modalWidth: CGFloat = {
                if useWideLayout { return 950 }
                if horizontalClass == .regular { return 720 }
                return 550
            }()
            
            ZStack {
                backgroundDimmer
                
                VStack(spacing: DS.Space.none) {
                    ScrollView(showsIndicators: false) {
                        adaptiveLayout(useWideLayout: useWideLayout)
                    }
                    
                    stickyFooterButton
                }
                .background(Color(UIColor.systemBackground))
                .cornerRadius(isHighContrast ? DS.Radius.none : DS.Radius.xxl)
                .overlay(modalStroke)
                .padding(isHighContrast ? DS.Space.none : DS.Space.gutter)
                .frame(maxWidth: modalWidth)
                .frame(maxHeight: isVertical ? .infinity : DS.Size.s850)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    @ViewBuilder
    private func adaptiveLayout(useWideLayout: Bool) -> some View {
        if useWideLayout {
            HStack(alignment: .center, spacing: DS.Space.xxxl) {
                stampView
                    .layoutPriority(1)
                
                VStack(alignment: .leading, spacing: DS.Space.section) {
                    headerTextSection(isCentered: false)
                    milestoneList
                }
            }
            .padding(DS.Space.xxxl)
        } else {
            VStack(spacing: DS.Space.hero) {
                stampView
                headerTextSection(isCentered: true)
                milestoneList
            }
            .padding(.horizontal, horizontalClass == .regular ? (DS.Space.hero + DS.Space.hero) : DS.Space.xl) // More padding for iPad
            .padding(.vertical, DS.Space.hero)
        }
    }

    private func headerTextSection(isCentered: Bool) -> some View {
        VStack(alignment: isCentered ? .center : .leading, spacing: DS.Space.m) {
            Text("Unlock Your Collection")
                // Text styles (about the old 34 / 22 pt), so the title grows with Dynamic Type
                .font(.system(horizontalClass == .regular ? .largeTitle : .title2, design: .rounded, weight: .semibold))
                .multilineTextAlignment(isCentered ? .center : .leading)
                .accessibilityAddTraits(.isHeader)
            
            Text("Every city mastered is a stamp earned.")
                .font(horizontalClass == .regular ? .title2 : .subheadline)
                .foregroundColor(isHighContrast ? .primary : .secondary)
                .multilineTextAlignment(isCentered ? .center : .leading)
        }
    }
    
    private var stampView: some View {
        let isWide = horizontalClass == .regular
        return VStack(spacing: isWide ? DS.Space.xl : DS.Space.l) {
            Image(systemName: "checkmark.seal.fill")
                .dsSymbolFont(isWide ? DS.SymbolSize.display : DS.SymbolSize.xxlPlus)
                .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                .modifier(PulseEffectModifier(isActive: true))
                .accessibilityHidden(true)

            VStack(spacing: DS.Space.s) {
                Text("PASSPORT STAMPED")
                    .font(.system(isWide ? .subheadline : .caption2, weight: .semibold))
                    .tracking(2)
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                
                Text("SAN FRANCISCO")
                    .font(.system(isWide ? .title : .title2, design: .serif)).bold()
                
                Text("DATE: \(internalDate)")
                    .font(.system(isWide ? .subheadline : .caption, design: .monospaced, weight: .bold))
                    .foregroundColor(isHighContrast ? .primary : .secondary)
            }

            VStack(spacing: DS.Space.s) {
                Text("DID YOU KNOW?")
                    .font(.system(isWide ? .caption : .caption2, weight: .semibold))
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                
                Text("While originally intended only as a protective sealant, the bridge’s signature ‘International Orange’ was made permanent when the architect realized its vibrant hue served as a perfect, high-contrast beacon against the San Francisco fog.")
                    .font(.system(isWide ? .subheadline : .footnote, design: .serif)).italic()
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, DS.Space.s)
        }
        .padding(isWide ? (DS.Space.hero + DS.Space.xs) : DS.Space.xlPlus)
        .frame(width: isWide ? DS.Size.s400 : DS.Size.s300)
        .background(stampBackground)
        .rotationEffect(.degrees(isHighContrast ? 0 : -2.5))
        // The sample stamp reads as one item, not five
        .accessibilityElement(children: .combine)
    }

    private var stampBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DS.Radius.large).fill(Color(UIColor.systemBackground))
            RoundedRectangle(cornerRadius: DS.Radius.large).strokeBorder(isHighContrast ? Color.primary : Color.adventureOrange.opacity(DS.Opacity.o20), lineWidth: 1)
            RoundedRectangle(cornerRadius: DS.Radius.button).strokeBorder(isHighContrast ? Color.primary : Color.adventureOrange, style: StrokeStyle(lineWidth: isHighContrast ? 4 : 3, dash: isHighContrast ? [] : [8, 4])).padding(DS.Space.s)
        }
    }

    private var milestoneList: some View {
        VStack(alignment: .leading, spacing: DS.Space.xl) {
            milestoneRow(icon: "map.fill", title: "Visit Landmarks", detail: "Mark buildings as discovered to reach 100% completion.")
            milestoneRow(icon: "camera.fill", title: "Capture the View", detail: "Add personal photos to create a custom gallery.")
            milestoneRow(icon: "checkmark.seal.fill", title: "Collect the Stamp", detail: "Complete a city to earn its official Passport seal.")
            milestoneRow(icon: "graduationcap.fill", title: "Ace the Quiz", detail: "Score perfectly on the architecture test to show your expertise.")
            milestoneRow(icon: "sparkles", title: "Generate Itinerary", detail: "Instantly create a smart travel plan for any city.")
            milestoneRow(
                    icon: "dollarsign.circle.fill",
                    title: "Convert Currency",
                    detail: "Check exchange rates instantly within the Travel Dossier."
                )
        }
    }

    private var stickyFooterButton: some View {
        Button(action: dismissHint) {
            Text("Unlock My First Stamp")
                .font(.headline.bold())
                .foregroundColor(isHighContrast ? Color(UIColor.systemBackground) : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, DS.Space.gutter)
                .background(isHighContrast ? Color.primary : Color.adventureOrange)
                .cornerRadius(DS.Radius.pill)
                .padding(.horizontal, horizontalClass == .regular ? DS.Space.rowIndent : DS.Space.xl)
                .padding(.vertical, DS.Space.xl)
        }
        .background(Color(UIColor.systemBackground).shadow(color: .black.opacity(DS.Opacity.o8), radius: 10, y: -5))
    }

    private var internalDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: Date()).uppercased()
    }

    private func milestoneRow(icon: String, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: DS.Space.gutter) {
            ZStack {
                Circle().fill(isHighContrast ? Color.primary : Color.adventureOrange.opacity(DS.Opacity.o10)).frame(width: DS.Size.s48, height: DS.Size.s48)
                Image(systemName: icon).dsSymbolFont(DS.SymbolSize.large, weight: .bold)
                    .foregroundColor(isHighContrast ? Color(UIColor.systemBackground) : Color.adventureOrange)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(title).font(.headline.bold())
                Text(detail).font(.footnote).accessibleSecondary(isHighContrast: isHighContrast)
                     .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
    
    private var backgroundDimmer: some View {
        Group {
            if isHighContrast { Color.black }
            else { Color.black.opacity(DS.Opacity.o45).background(.ultraThinMaterial) }
        }
        .ignoresSafeArea()
        .onTapGesture { dismissHint() }
    }

    private var modalStroke: some View {
        RoundedRectangle(cornerRadius: isHighContrast ? DS.Radius.none : DS.Radius.xxl)
            .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 4)
    }

    private func dismissHint() {
        DS.Haptics.play(.dismiss)
        withAnimation(DS.Motion.gentle) {
            hasSeenHint = true
            // Do not auto-select San Francisco on first-run. Instead, leave the detail pane showing the
            // ZeroProgressHeader / "Unlock your first badge" placeholder so users can begin there.
            selectedCity = nil
            // Keep continent and country expansion state unchanged so the sidebar remains as the user left it.
        }
    }
}

// Small helper modifier to apply an accessible 'secondary' color that adapts to dark mode and high-contrast
private struct AccessibleSecondary: ViewModifier {
    @Environment(\.colorScheme) var colorScheme
    let isHighContrast: Bool
    func body(content: Content) -> some View {
        let c: Color
        if isHighContrast { c = .primary }
        else if colorScheme == .dark { c = Color.primary.opacity(DS.Opacity.o85) }
        else { c = Color.primary.opacity(DS.Opacity.o95) }
        return content.foregroundColor(c)
    }
}

private extension View {
    func accessibleSecondary(isHighContrast: Bool) -> some View {
        modifier(AccessibleSecondary(isHighContrast: isHighContrast))
    }
}
