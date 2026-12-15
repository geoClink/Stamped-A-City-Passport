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
    
    var emptySearchContent: some View {
        VStack(spacing: DS.Space.gutter) {
            Image(systemName: "mappin.slash.circle.fill")
                .dsSymbolFont(DS.SymbolSize.xl)
                .accessibleSecondary(isHighContrast: isHighContrast).opacity(0.6)
                .accessibilityHidden(true)
            Text("No Results")
                .font(.headline)
            Text("Try a city, landmark, architect or state.")
                .font(.subheadline)
                .accessibleSecondary(isHighContrast: isHighContrast)
                 .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, DS.Space.hero)
        .listRowBackground(Color.clear)
    }
    
    func cityCountrySection(country: CityLocation.Country, cities: [CityLocation.City]) -> some View {
        let isExpanded = Binding {
            expandedCountries[country, default: false]
        } set: { newValue in
            if newValue { DS.Haptics.play(.selection) }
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
            if newValue { DS.Haptics.play(.selection) }
            expandedCampusGroups[group.id] = newValue
        }
        let isMastered = viewModel.isCampusGroupMastered(group)
        let header: CountryHeaderLabel
        switch group.kind {
        case .country:
            header = CountryHeaderLabel(title: group.title,
                                        congratsMessage: group.campuses.first?.country.congratsMessage ?? "CONGRATULATIONS!",
                                        masterBadge: "COUNTRY MASTER", isMastered: isMastered, isHighContrast: isHighContrast)
        case .conference:
            header = CountryHeaderLabel(title: group.title, congratsMessage: "CONGRATULATIONS!", masterBadge: "CONFERENCE MASTER",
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
            DS.Haptics.play(.selection)
            selectedCity = city
        }
        // A tap gesture, not a Button, so VoiceOver needs telling that the row opens something
        .accessibilityAddTraits(.isButton)
    }

    var headerSection: some View {
        // One gap everywhere on home: between these blocks and between the list sections
        VStack(spacing: DS.Space.m) {
            // The welcome banner stays until the first stamp of any kind, city or campus
            if CityViewModel.showsWelcomeBanner(stampCount: viewModel.stampCount) {
                ZeroProgressHeader(isHighContrast: isHighContrast)
            } else {
                ProgressHeaderView(viewModel: viewModel, isHighContrast: isHighContrast) {
                    DS.Haptics.play(.selection)
                    showingPassport = true
                }
            }
            // My College List now leads the Campuses filter below, so it no longer has a card here
            VStack(spacing: DS.Space.none) {
                quickActions
                // Hidden unless today's events involve one of the app's places
                OnThisDayCard(landmarks: Dictionary(viewModel.allCities.map { ($0.name, $0.buildings.map(\.name)) },
                                                    uniquingKeysWith: +),
                              // Stamped's "Minnesota" is Minneapolis; the feed's article is the whole state
                              cities: viewModel.allCities.filter { $0 != .minnesota }.map(\.name),
                              topGap: DS.Space.m,
                              onSelectCity: openCity(named:))
                // Cross the Bridge: all the bridges with a 3D drive, and how many are done
                BridgesCard(isHighContrast: isHighContrast, topGap: DS.Space.m) {
                    DS.Haptics.play(.selection)
                    showingBridges = true
                }
                // "Interested in entertainment?" and "Sports fans": themed sets to stamp
                ForEach(ThemedCollection.all) { theme in
                    ThemedCollectionCard(theme: theme, isHighContrast: isHighContrast, topGap: DS.Space.m) { set in
                        selectedThemedSet = set
                    }
                }
            }
        }
    }

    /// My Journey, Achievements, World Map and My Trips, each with its name under the icon.
    /// (They used to be four unlabeled icons in the top bar.)
    private var quickActions: some View {
        // Four across, or two by two at the largest text sizes so the labels aren't cut off.
        // A plain Grid: a lazy grid inside a List row keeps its old column widths when text size changes.
        let tiles: [AnyView] = [
            AnyView(quickAction("My Journey", systemImage: "chart.bar.fill") { showingMyJourney = true }),
            AnyView(quickAction("Achievements", systemImage: "trophy.fill") { showingAchievements = true }),
            AnyView(quickAction("World Map", systemImage: "globe") { showingWorldMap = true }),
            AnyView(quickAction("My Trips", systemImage: "suitcase.fill", hint: "Your trips, including New Trip Anywhere") { showingMyTrips = true }),
        ]
        // One per row at the very largest sizes: two across still cut off "Achievements"
        let perRow = dynamicTypeSize >= .accessibility3 ? 1 : (dynamicTypeSize.isAccessibilitySize ? 2 : 4)
        return Grid(horizontalSpacing: DS.Space.m, verticalSpacing: DS.Space.m) {
            ForEach(Array(stride(from: 0, to: tiles.count, by: perRow)), id: \.self) { start in
                GridRow {
                    ForEach(start..<min(start + perRow, tiles.count), id: \.self) { index in
                        tiles[index]
                    }
                }
            }
        }
    }

    private func quickAction(_ title: LocalizedStringKey, systemImage: String, hint: LocalizedStringKey? = nil,
                             action: @escaping () -> Void) -> some View {
        // Not a Button: inside a List row, every Button in the row fires on any tap,
        // so tapping World Map opened all four screens. A tap gesture on each tile doesn't.
        VStack(spacing: DS.Space.xsPlus) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(brandColor)
                .accessibilityHidden(true)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, DS.Space.xs)
        .frame(maxWidth: .infinity, minHeight: 52)
        .padding(.vertical, DS.Space.xsPlus)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .fill(isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
        // Lifts under the iPad pointer and the Mac's mouse
        .hoverEffect(.lift)
        .onTapGesture {
            DS.Haptics.play(.selection)
            action()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
        .accessibilityHint(hint.map { Text($0) } ?? Text(""))
        // Four across stops fitting at the largest text sizes, so these stop growing at XXXL
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    var welcomePlaceholder: some View {
        VStack(spacing: DS.Space.xl) {
            ZStack {
                Circle()
                    .fill(isHighContrast ? .secondary : Color.adventureOrange.opacity(0.1))
                    .frame(width: 120, height: 120)
                Image(systemName: "map.fill")
                    .dsSymbolFont(DS.SymbolSize.hero)
                    .foregroundColor(isHighContrast ? .primary : Color.adventureOrange.opacity(0.8))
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
    
    /// Only Settings stays up here; the other screens are labeled tiles at the top of the list.
    var sidebarToolbar: some ToolbarContent {
        AppToolbarItem(placement: .navigationBarLeading) {
            Button {
                DS.Haptics.play(.selection)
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
                    DS.Haptics.play(.selection)
                    withAnimation(.spring()) { columnVisibility = .all }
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
            DS.Haptics.play(.selection)
            showingPassport = true
        }) {
            HStack(spacing: DS.Space.m) {
                Image(systemName: passportStampCount > 0 ? "book.pages.fill" : "book.closed.fill")
                    .accessibilityHidden(true)
                Text("My Passport").fontWeight(.bold)
                Text("\(passportStampCount)")
                    .font(.caption2.bold())
                    .padding(DS.Space.xsPlus)
                    .background(isHighContrast ? Color(UIColor.systemBackground) : .white.opacity(0.2))
                    .foregroundColor(isHighContrast ? .primary : .white)
                    .clipShape(Circle())
                    // Read as the button's value instead of a bare number
                    .accessibilityHidden(true)
            }
            .padding(.vertical, hasRoomForWideLayout ? DS.Space.lPlus : DS.Space.mPlus)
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
        DS.Haptics.play(.impact)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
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
    let congratsMessage: String
    let masterBadge: LocalizedStringKey
    let isMastered: Bool
    let isHighContrast: Bool
    @Environment(\.colorScheme) var colorScheme

    init(country: CityLocation.Country, isMastered: Bool, isHighContrast: Bool) {
        self.init(title: country.localizedName.localizedUppercase, congratsMessage: country.congratsMessage,
                  masterBadge: "COUNTRY MASTER", isMastered: isMastered, isHighContrast: isHighContrast)
    }

    /// Also used for the conference groups inside "Campus Architecture".
    init(title: String, congratsMessage: String, masterBadge: LocalizedStringKey, isMastered: Bool, isHighContrast: Bool) {
        self.title = title
        self.congratsMessage = congratsMessage
        self.masterBadge = masterBadge
        self.isMastered = isMastered
        self.isHighContrast = isHighContrast
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.xsPlus) {
            if isMastered {
                Text(congratsMessage)
                    // A text style, so it grows with Dynamic Type (was a fixed 10 pt)
                    .font(DS.Typography.label)
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                    .tracking(1.2)
            }
            
            HStack(alignment: .center, spacing: DS.Space.s) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(isHighContrast ? .black : .bold)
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
                    .font(.caption2.weight(.black))
                    .padding(.horizontal, DS.Space.s)
                    .padding(.vertical, DS.Space.xs)
                    .background(isHighContrast ? Color.primary : Color.adventureOrange.opacity(0.15))
                    .foregroundColor(isHighContrast ? Color(UIColor.systemBackground) : Color.adventureOrange)
                    .cornerRadius(DS.Radius.tiny)
                    .overlay(
                        RoundedRectangle(cornerRadius: DS.Radius.tiny)
                            .stroke(isHighContrast ? .clear : Color.adventureOrange.opacity(0.3), lineWidth: 1)
                    )
            }
        }
        .padding(.vertical, DS.Space.sPlus)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var headerColor: Color {
        // High contrast wins
        if isHighContrast { return .primary }
        // Mastered countries use primary color
        if isMastered { return .primary }
        // In dark mode, system .secondary may be low contrast; use a stronger primary-based color
        if colorScheme == .dark { return Color.primary.opacity(0.88) }
        // Light mode: use nearly full primary to ensure >=4.5:1 contrast against white backgrounds
        return Color.primary.opacity(0.95)
    }
}

struct ZeroProgressHeader: View {
    let isHighContrast: Bool
    @Environment(\.colorScheme) private var colorScheme
    
    private var accent: Color { isHighContrast ? .primary : Color.adventureOrange }
    private var cardBG: Color {
        isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground
    }

    // Accessible secondary color: strong enough in light mode to meet contrast requirements,
    // slightly softer in dark mode, and full primary for high-contrast accessibility setting.
    private var accessibleSecondary: Color {
        if isHighContrast { return .primary }
        if colorScheme == .dark { return Color.primary.opacity(0.85) }
        return Color.primary.opacity(0.95)
    }

    /// A slim banner, not a full card: new users should see the cities and campuses
    /// right away, not a screen-sized welcome message.
    var body: some View {
        HStack(spacing: DS.Space.mPlus) {
            ZStack {
                Circle()
                    .fill(accent.opacity(isHighContrast ? 0 : 0.1))
                    .frame(width: 48, height: 48)
                Image(systemName: "building.columns.fill")
                    .font(.title3)
                    .foregroundColor(accent)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DS.Space.micro) {
                // Same eyebrow voice as the section headers (DSSectionHeader)
                Text("YOUR ODYSSEY AWAITS")
                    .font(DS.Typography.label)
                    .tracking(1.2)
                    .foregroundColor(accessibleSecondary)
                // "Stamp", not "badge": achievements can already be unlocked before the first stamp
                Text("Collect your first stamp")
                    .font(.headline)
                    .foregroundColor(.primary)
                Text("Pick a city or campus below, then stamp every landmark.")
                    .font(.footnote)
                    .foregroundColor(accessibleSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(DS.Space.mPlus)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .strokeBorder(
                    accent.opacity(isHighContrast ? 1 : 0.4),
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
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                        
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
                
                VStack(spacing: DS.Space.sPlus) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.secondary.opacity(0.15))
                            
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: isHighContrast ? [.primary] : [Color.adventureOrange, .orange],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * CGFloat(progressRatio))
                                .shadow(color: (isHighContrast ? Color.clear : Color.adventureOrange.opacity(0.4)), radius: 6, x: 0, y: 0)
                        }
                    }
                    .frame(height: 12)
                    .accessibilityHidden(true) // The text above already says the progress
                    
                    if progressPercentage < 100 {
                        // Stacked at accessibility text sizes so the city and campus counts don't squeeze
                        let countsLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
                            : AnyLayout(HStackLayout())
                        countsLayout {
                            Text("Only: \(viewModel.totalCities - viewModel.masteredCount) more cities")
                                .font(.caption2)
                                .foregroundColor(.secondary)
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
                            Image(systemName: "flag.checkered")
                                .font(.caption2)
                                .foregroundColor(.secondary.opacity(0.5))
                                .accessibilityHidden(true)
                        }
                        // Left-aligned when the counts stack at accessibility sizes
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Label("Global Master Achieved!", systemImage: "checkmark.seal.fill")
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
                    .fill(isCompleted ? Color.adventureOrange.opacity(0.2) : Color.gray.opacity(0.1))
                
                Text(city.details.airportCode)
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(isCompleted ? (isHighContrast ? .primary : Color.adventureOrange) : (isHighContrast ? .primary : (colorScheme == .dark ? Color.primary.opacity(0.85) : Color.primary.opacity(0.95))))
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
                .frame(maxHeight: isVertical ? .infinity : 850)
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
                .font(.system(horizontalClass == .regular ? .largeTitle : .title2, design: .rounded, weight: .black))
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
                    .font(.system(isWide ? .subheadline : .caption2, weight: .black))
                    .tracking(2)
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                
                Text("SAN FRANCISCO")
                    .font(.system(isWide ? .title : .title2, design: .serif)).bold()
                
                Text("DATE: \(internalDate)")
                    .font(.system(isWide ? .subheadline : .caption, design: .monospaced, weight: .bold))
                    .foregroundColor(isHighContrast ? .primary : .secondary)
            }

            VStack(spacing: DS.Space.xsPlus) {
                Text("DID YOU KNOW?")
                    .font(.system(isWide ? .caption : .caption2, weight: .heavy))
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                
                Text("While originally intended only as a protective sealant, the bridge’s signature ‘International Orange’ was made permanent when the architect realized its vibrant hue served as a perfect, high-contrast beacon against the San Francisco fog.")
                    .font(.system(isWide ? .subheadline : .footnote, design: .serif)).italic()
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, DS.Space.s)
        }
        .padding(isWide ? (DS.Space.hero + DS.Space.xs) : DS.Space.xlPlus)
        .frame(width: isWide ? 400 : 300)
        .background(stampBackground)
        .rotationEffect(.degrees(isHighContrast ? 0 : -2.5))
        // The sample stamp reads as one item, not five
        .accessibilityElement(children: .combine)
    }

    private var stampBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DS.Radius.large).fill(Color(UIColor.systemBackground))
            RoundedRectangle(cornerRadius: DS.Radius.large).strokeBorder(isHighContrast ? Color.primary : Color.adventureOrange.opacity(0.2), lineWidth: 1)
            RoundedRectangle(cornerRadius: DS.Radius.button).strokeBorder(isHighContrast ? Color.primary : Color.adventureOrange, style: StrokeStyle(lineWidth: isHighContrast ? 4 : 3, dash: isHighContrast ? [] : [8, 4])).padding(DS.Space.xsPlus)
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
        .background(Color(UIColor.systemBackground).shadow(color: .black.opacity(0.08), radius: 10, y: -5))
    }

    private var internalDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: Date()).uppercased()
    }

    private func milestoneRow(icon: String, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: DS.Space.gutter) {
            ZStack {
                Circle().fill(isHighContrast ? Color.primary : Color.adventureOrange.opacity(0.1)).frame(width: 48, height: 48)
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
            else { Color.black.opacity(0.45).background(.ultraThinMaterial) }
        }
        .ignoresSafeArea()
        .onTapGesture { dismissHint() }
    }

    private var modalStroke: some View {
        RoundedRectangle(cornerRadius: isHighContrast ? DS.Radius.none : DS.Radius.xxl)
            .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 4)
    }

    private func dismissHint() {
        DS.Haptics.play(.heavy)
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
        else if colorScheme == .dark { c = Color.primary.opacity(0.85) }
        else { c = Color.primary.opacity(0.95) }
        return content.foregroundColor(c)
    }
}

private extension View {
    func accessibleSecondary(isHighContrast: Bool) -> some View {
        modifier(AccessibleSecondary(isHighContrast: isHighContrast))
    }
}
