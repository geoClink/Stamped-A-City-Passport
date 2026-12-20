//
//  PassportGalleryView.swift
//  Stamped
//
//  Created by George Clinkscales on 2/7/26.
//


import SwiftUI

struct PassportGalleryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    // MARK: - Settings & Data
    @AppStorage("reduce_motion") var reduceMotion = false
    @AppStorage("high_contrast_mode") var highContrast = false
    @AppStorage("haptics_enabled") var hapticsEnabled = true
    @ObservedObject var progressManager = GlobalProgressManager.shared
    
    let cities: [CityLocation.City]
    @State private var selectedCity: CityLocation.City?
    @State private var selectedCountry: CityLocation.Country?
    @State private var showingShareCard = false
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #elseif !os(visionOS)
    @State private var showingMyJourney = false
    @State private var showingAchievements = false
    @State private var showingWorldMap = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    /// iPad: the Campuses entry in the sidebar is showing instead of a country
    @State private var showingCampusPage = false
    /// Filters the stamps by city or country name
    @State private var searchText = ""

    /// Decorative icons scale with the text around them
    @ScaledMetric(relativeTo: .largeTitle) private var trophySize: CGFloat = 70
    @ScaledMetric(relativeTo: .largeTitle) private var emptyIconSize: CGFloat = 80
    @ScaledMetric(relativeTo: .title3) private var shortcutIconHeight: CGFloat = 24
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    // MARK: - Platform Detection & Adaptive Colors
    @Environment(\.hasRoomForWideLayout) private var hasRoomForWideLayout
    
    private var brandColor: Color {
        if highContrast {
            return colorScheme == .dark ? .white : .black
        }
        return DS.Palette.accent
    }
    
    /// Gold is for mastery only: a country with every city stamped
    private var masteryColor: Color { highContrast ? brandColor : DS.Palette.gold }

    var body: some View {
        Group {
            if hasRoomForWideLayout {
                NavigationSplitView {
                    sidebarList
                        .navigationTitle("Countries")
                        .searchable(text: $searchText, placement: .sidebar, prompt: searchPrompt)
                        .macContentButtonStyle()
                        #if os(iOS)
                        // Room for long words at the largest text sizes, where they broke in the middle
                        .navigationSplitViewColumnWidth(
                            min: 320,
                            ideal: dynamicTypeSize.isAccessibilitySize ? 480 : 375,
                            max: 520
                        )
                        #endif
                } detail: {
                    Group {
                        if showingCampusPage {
                            ScrollView { campusSection(columns: [GridItem(.adaptive(minimum: 220))]).padding(DS.Space.section) }
                                .background(pageBackground)
                        } else if let country = selectedCountry {
                            passportPage(for: country)
                        } else {
                            emptyBookState
                        }
                    }
                    .macContentButtonStyle()
                }
                // Mac: the split view's sidebar button gets the normal round toolbar look
                .macToolbarButtonStyle()
                .onAppear {
                    guard selectedCountry == nil, !showingCampusPage else { return }
                    // Open on a page with stamps, not on the alphabetically first country
                    if let stampedCountry = sortedCountries.first(where: hasStamps) {
                        selectedCountry = stampedCountry
                    } else if !stampedCampuses.isEmpty {
                        showingCampusPage = true
                    } else {
                        selectedCountry = sortedCountries.first
                    }
                }
            } else {
                NavigationStack {
                    ScrollView {
                        VStack(spacing: DS.Space.section) {
                            if isSearching {
                                if !hasSearchResults { noResultsState }
                            } else {
                                VStack(spacing: DS.Space.m) {
                                    passportHeader
                                    #if !os(visionOS)
                                    progressShortcuts
                                    #endif
                                }
                            }
                            // Campuses first: the countries below are mostly locked cities
                            campusSection(columns: stampColumns)
                            // A Cities header to match Campuses, so the country groups below
                            // read as cities rather than more campuses
                            if !visibleCountries.isEmpty {
                                VStack(alignment: .leading, spacing: DS.Space.l) {
                                    citiesHeader
                                    VStack(spacing: DS.Space.section) { countryGridSection }
                                }
                            }
                        }
                        .dsPageMargin()
                        .padding(.vertical, DS.Space.l)
                    }
                    #if os(macOS)
                    .searchable(text: $searchText, prompt: searchPrompt)
                    #else
                    .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: searchPrompt)
                    #endif
                    .navigationTitle("Your Passport")
                    .navigationBarTitleDisplayMode(.inline)
                    .background(pageBackground)
                    .toolbar {
                        AppToolbarItem(placement: .navigationBarLeading) {
                            Button {
                                showingShareCard = true
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                                    .foregroundStyle(brandColor)
                            }
                            .accessibilityLabel("Share Passport")
                        }
                        AppToolbarItem(placement: .confirmationAction) {
                            Button("Done") { dismiss() }
                                .closesWithCommandW()
                                .fontWeight(highContrast ? .black : .bold)
                                .foregroundColor(brandColor)
                        }
                    }
                    .sheet(isPresented: $showingShareCard) { PassportShareCardView() }
                }
            }
        }
        .accentColor(brandColor)
        .sheet(item: $selectedCity) { city in
            ZoomedStampView(city: city, passedHighContrast: highContrast)
        }
        #if !os(macOS) && !os(visionOS)
        .fullScreenCover(isPresented: $showingMyJourney) { MyJourneyView() }
        .sheet(isPresented: $showingAchievements) {
            AchievementsView()
                .presentationSizing(.page)
        }
        // A sheet on iPhone, full screen on iPad, where a small sheet's legend covered the map
        .sheet(isPresented: worldMapBinding(fullScreen: false)) { WorldMapView() }
        .fullScreenCover(isPresented: worldMapBinding(fullScreen: true)) { WorldMapView() }
        #endif
    }
}

// MARK: - My Journey, Achievements and World Map
#if !os(visionOS)
private extension PassportGalleryView {
    /// Everything about how far you've got, in one place. (These were tiles on the home screen.)
    var progressShortcuts: some View {
        // Three across, or one per row at accessibility sizes so the names aren't cut off
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: DS.Space.m))
            : AnyLayout(HStackLayout(spacing: DS.Space.m))
        return layout {
            shortcut("My Journey", systemImage: "chart.bar.fill") {
                #if os(macOS)
                openPanel(MacWindowID.myJourney)
                #else
                showingMyJourney = true
                #endif
            }
            shortcut("Achievements", systemImage: "trophy.fill") {
                #if os(macOS)
                openPanel(MacWindowID.achievements)
                #else
                showingAchievements = true
                #endif
            }
            shortcut("World Map", systemImage: "globe") {
                #if os(macOS)
                openPanel(MacWindowID.worldMap)
                #else
                showingWorldMap = true
                #endif
            }
        }
    }

    func shortcut(_ title: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) -> some View {
        // A tap gesture, not a Button: on iPad these share one List row, where
        // every Button in the row fires on any tap
        VStack(spacing: DS.Space.xsPlus) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(brandColor)
                // Same height for every symbol, so the three cards match
                .frame(height: shortcutIconHeight)
                .accessibilityHidden(true)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .dsCard(padding: DS.Space.m, isHighContrast: highContrast)
        .contentShape(Rectangle())
        .hoverEffect(.lift)
        .onTapGesture {
            DS.Haptics.play(.tap)
            action()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
        // Past this, "Achievements" is wider than the iPad's sidebar and gets cut off
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    #if os(macOS)
    /// Mac: these are windows; the passport sheet closes so it doesn't sit on top of them
    func openPanel(_ id: String) {
        dismiss()
        openWindow(id: id)
    }
    #else
    func worldMapBinding(fullScreen: Bool) -> Binding<Bool> {
        Binding(
            get: { showingWorldMap && (horizontalSizeClass == .regular) == fullScreen },
            set: { showingWorldMap = $0 }
        )
    }
    #endif
}
#endif

// MARK: - Layout
private extension PassportGalleryView {
    var pageBackground: Color {
        highContrast ? (colorScheme == .dark ? .black : .white) : DS.Palette.pageBackground
    }

    /// iPad sidebar color: a solid gray a shade off the page, so the two columns stay apart
    var sidebarBackground: Color {
        if highContrast { return pageBackground }
        return colorScheme == .dark ? Color(.secondarySystemBackground) : Color(.systemGray5)
    }

    /// Two stamps per row on iPhone; one at accessibility sizes so names aren't crushed
    var stampColumns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: DS.Space.m), count: count)
    }
}

private extension View {
    /// iPad: a solid sidebar, plus a strip of the same color behind "Countries" and the
    /// search field. iOS 26's bar is see-through, so country names showed through it
    /// when the list scrolled. The Mac keeps its native sidebar.
    @ViewBuilder
    func solidSidebarBackground(_ color: Color) -> some View {
        #if os(macOS) || os(visionOS)
        // The Mac and Vision Pro keep their native sidebar (glass on visionOS)
        self
        #else
        let solid = self
            .scrollContentBackground(.hidden)
            .background(color)
            .overlay {
                // The bar's height is the list's top safe-area inset, so fill exactly that
                GeometryReader { proxy in
                    color
                        .frame(height: proxy.safeAreaInsets.top)
                        .ignoresSafeArea(edges: .top)
                }
                .allowsHitTesting(false)
            }
        if #available(iOS 26.0, *) {
            // iOS 26 also draws a blurred copy of the rows into the bar (the "scroll edge
            // effect"), on top of our strip. The strip already hides the rows, so turn it off.
            solid.scrollEdgeEffectHidden(true, for: .top)
        } else {
            solid
        }
        #endif
    }
}

// MARK: - iPad Sidebar & Page Views
private extension PassportGalleryView {
    var sidebarList: some View {
        List(selection: $selectedCountry) {
            // The same progress card as on iPhone, at the top of the sidebar
            if !isSearching {
                Section {
                    VStack(spacing: DS.Space.m) {
                        passportHeader
                        #if !os(visionOS)
                        progressShortcuts
                        #endif
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            // Campuses first, like on iPhone, so they aren't buried below 60+ countries
            if !allCampuses.isEmpty && (!isSearching || !campusesToShow.isEmpty) {
                Section {
                    Button {
                        selectedCountry = nil
                        showingCampusPage = true
                    } label: {
                        sidebarRowLayout {
                            Label {
                                Text(NSLocalizedString("All Campuses", comment: "Passport, iPad sidebar: the row that opens every campus stamp"))
                                    .foregroundStyle(.primary)
                            } icon: {
                                Image(systemName: "graduationcap.fill")
                                    .foregroundStyle(brandColor)
                            }
                            .font(.headline)
                            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                            Text("\(stampedCampuses.count)/\(allCampuses.count)")
                                .font(DS.Typography.data)
                                .lineLimit(1)
                                .foregroundStyle(.secondary)
                                // Read as "3 of 101", not "3 slash 101"
                                .accessibilityLabel(Text("\(stampedCampuses.count) of \(allCampuses.count)"))
                        }
                    }
                    .listRowBackground(showingCampusPage ? brandColor.opacity(DS.Opacity.o10) : Color.clear)
                } header: {
                    DSSectionHeader(title: "CAMPUSES", systemImage: "graduationcap.fill", isHighContrast: highContrast) { EmptyView() }
                }
            }
            Section {
                ForEach(visibleCountries, id: \.self) { country in
                    countryRow(country)
                }
            } header: {
                // Same Cities header as on iPhone, so countries read as city groups
                citiesHeader
            }
        }
        .solidSidebarBackground(sidebarBackground)
        .onChange(of: selectedCountry) { _, country in
            if country != nil { showingCampusPage = false }
        }
    }

    /// Name and count side by side; the count goes under the name at accessibility text sizes
    var sidebarRowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
            : AnyLayout(HStackLayout())
    }

    func countryRow(_ country: CityLocation.Country) -> some View {
            NavigationLink(value: country) {
                sidebarRowLayout {
                    Text(country.passportName)
                        .font(.headline)
                    if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                    if isCountryComplete(country) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(masteryColor)
                            .accessibilityLabel("All cities stamped")
                    } else {
                        // Stamped cities out of the country's total, like the Campuses count
                        let inCountry = groupedCities[country] ?? []
                        let done = inCountry.filter { isCityCompleted($0) }.count
                        Text("\(done)/\(inCountry.count)")
                            .font(DS.Typography.data)
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel(Text("\(done) of \(inCountry.count)"))
                    }
                }
            }
            .listRowBackground(selectedCountry == country ? brandColor.opacity(DS.Opacity.o10) : Color.clear)
    }
    
    func passportPage(for country: CityLocation.Country) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.section) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: DS.Space.xs) {
                        Text("JOURNEY LOG")
                            .font(.caption2.monospaced().bold())
                            .foregroundColor(brandColor)
                            .tracking(2)
                        
                        // Shrinks rather than breaking a long name mid-word
                        Text(country.passportName.localizedUppercase)
                            .font(.system(.largeTitle, design: .serif).weight(.black))
                            .foregroundColor(brandColor)
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .accessibilityAddTraits(.isHeader)
                    }
                    Spacer(minLength: DS.Space.l)
                    if isCountryComplete(country) {
                        Image(systemName: "trophy.circle.fill")
                            .font(.system(size: trophySize))
                            .foregroundColor(masteryColor)
                            .accessibilityLabel("All cities stamped")
                    }
                }
                
                Capsule()
                    .fill(brandColor)
                    .frame(height: DS.Size.s4)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: DS.Space.xl)], spacing: DS.Space.xl) {
                    let countryCities = visibleCities(in: country)
                    ForEach(countryCities) { city in
                        if isCityCompleted(city) {
                            MiniPassportStamp(city: city, highContrast: highContrast)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if hapticsEnabled { DS.Haptics.play(.tap) }
                                    selectedCity = city
                                }
                                .accessibilityAddTraits(.isButton)
                        } else {
                            LockedStampView(cityName: city.name, isHighContrast: highContrast)
                        }
                    }
                }
            }
            .padding(DS.Space.section)
        }
        .background(pageBackground)
        .toolbar {
            AppToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .fontWeight(highContrast ? .black : .bold)
                    .foregroundColor(brandColor)
            }
        }
    }
    
    /// Shown when the search matches no city, country or campus
    var noResultsState: some View {
        VStack(spacing: DS.Space.m) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(String(format: NSLocalizedString("No stamps match \u{201C}%@\u{201D}", comment: "Passport search: nothing matches, e.g. No stamps match “Paris”"), searchQuery))
                .font(.headline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, DS.Space.section)
    }

    var emptyBookState: some View {
        VStack(spacing: DS.Space.xl) {
            Image(systemName: "map.fill")
                .font(.system(size: emptyIconSize))
                .foregroundStyle(brandColor)
                .accessibilityHidden(true)
            Text("Select a country to view your stamps")
                .font(.title2.bold())
                .foregroundColor(highContrast ? brandColor : .secondary)
                .multilineTextAlignment(.center)
        }
        .padding(DS.Space.section)
    }
}

// MARK: - iPhone Header & Sections
private extension PassportGalleryView {
    var passportHeader: some View {
        VStack(spacing: DS.Space.l) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text("EXPLORATION PROGRESS")
                        .font(DS.Typography.label)
                        .tracking(1.2)
                        .foregroundColor(highContrast ? brandColor : .white.opacity(DS.Opacity.o80))
                        // Two lines at the largest text sizes, where one was cut off
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    
                    Text(String(format: NSLocalizedString("%d Cities Stamped", comment: "Passport header: completed cities"), completedCount))
                        .font(.title2.bold())
                        .foregroundColor(highContrast ? brandColor : .white)
                        .minimumScaleFactor(0.7)
                    if !allCampuses.isEmpty {
                        Text(String(format: NSLocalizedString("%d of %d campuses", comment: "Passport header: completed campuses, e.g. 2 of 101 campuses"), stampedCampuses.count, allCampuses.count))
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(highContrast ? brandColor : .white.opacity(DS.Opacity.o85))
                            // Shrinks a little at the largest text sizes, where it was cut off
                            .minimumScaleFactor(0.7)
                    }
                }
                Spacer(minLength: DS.Space.s)
                // Decorative; at accessibility text sizes the words need its width
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: "globe.americas.fill")
                        .font(.largeTitle)
                        .foregroundColor(highContrast ? brandColor : .white.opacity(DS.Opacity.o50))
                        .accessibilityHidden(true)
                }
            }
            
            ProgressView(value: Double(completedCount), total: Double(max(cityCount, 1)))
                .tint(highContrast ? brandColor : .white)
                .background(highContrast ? brandColor.opacity(DS.Opacity.o20) : Color.black.opacity(DS.Opacity.o10))
                .scaleEffect(x: 1, y: 2.5)
                .clipShape(Capsule())
        }
        .padding(DS.Space.xl)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .fill(highContrast ? (colorScheme == .dark ? Color.black : Color.white) : DS.Palette.accent)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .stroke(highContrast ? brandColor : Color.clear, lineWidth: 2)
        )
    }

    /// Group header over the country sections, styled like the Campuses header
    var citiesHeader: some View {
        DSSectionHeader(title: "CITIES", systemImage: "building.2.fill", isHighContrast: highContrast) {
            Text("\(completedCount)/\(cityCount)")
                .font(DS.Typography.data)
                .foregroundColor(brandColor)
                .accessibilityLabel(Text("\(completedCount) of \(cityCount)"))
        }
    }

    var countryGridSection: some View {
        ForEach(visibleCountries, id: \.self) { country in
            VStack(alignment: .leading, spacing: DS.Space.m) {
                // One line, shrinking to fit, so long names like ARGENTINA never break mid-word.
                // Country names aren't translated, so the key just shows as written.
                DSSectionHeader(title: LocalizedStringKey(country.passportName), isHighContrast: highContrast) {
                    if isCountryComplete(country) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(masteryColor)
                            .accessibilityLabel("All cities stamped")
                    }
                }
                
                LazyVGrid(columns: stampColumns, spacing: DS.Space.m) {
                    let countryCities = visibleCities(in: country)
                    ForEach(countryCities) { city in
                        if isCityCompleted(city) {
                            MiniPassportStamp(city: city, highContrast: highContrast)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if hapticsEnabled { DS.Haptics.play(.tap) }
                                    selectedCity = city
                                }
                                .accessibilityAddTraits(.isButton)
                        } else {
                            LockedStampView(cityName: city.name, isHighContrast: highContrast)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Campus stamps
private extension PassportGalleryView {
    /// Stamped campuses in school colors. Locked campuses aren't listed (there are 101);
    /// the count says how many are left.
    @ViewBuilder
    func campusSection(columns: [GridItem]) -> some View {
        if isSearching {
            // A search lists matching campuses, locked ones too, so a school is easy to find
            if !campusesToShow.isEmpty {
                VStack(alignment: .leading, spacing: DS.Space.m) {
                    DSSectionHeader(title: "CAMPUSES", systemImage: "graduationcap.fill", isHighContrast: highContrast) { EmptyView() }
                    LazyVGrid(columns: columns, spacing: DS.Space.m) {
                        ForEach(campusesToShow) { campus in
                            if isCityCompleted(campus) {
                                MiniPassportStamp(city: campus, highContrast: highContrast)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        if hapticsEnabled { DS.Haptics.play(.tap) }
                                        selectedCity = campus
                                    }
                                    .accessibilityAddTraits(.isButton)
                            } else {
                                LockedStampView(cityName: campus.name, isHighContrast: highContrast)
                            }
                        }
                    }
                }
            }
        } else {
            allCampusesSection(columns: columns)
        }
    }

    func allCampusesSection(columns: [GridItem]) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader(title: "CAMPUSES", systemImage: "graduationcap.fill", isHighContrast: highContrast) {
                Text("\(stampedCampuses.count)/\(allCampuses.count)")
                    .font(DS.Typography.data)
                    .foregroundColor(brandColor)
                    .accessibilityLabel(Text("\(stampedCampuses.count) of \(allCampuses.count)"))
            }
            if stampedCampuses.isEmpty {
                Text(NSLocalizedString("Stamp every landmark on a campus to add its stamp here, in school colors.", comment: "Passport: empty campus section"))
                    .font(.subheadline)
                    .foregroundColor(highContrast ? brandColor : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                LazyVGrid(columns: columns, spacing: DS.Space.m) {
                    ForEach(stampedCampuses) { campus in
                        MiniPassportStamp(city: campus, highContrast: highContrast)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if hapticsEnabled { DS.Haptics.play(.tap) }
                                selectedCity = campus
                            }
                            .accessibilityAddTraits(.isButton)
                    }
                }
            }
        }
    }
}

// MARK: - Logic Helpers
extension PassportGalleryView {
    /// Real cities by country page; campuses get their own section, not a country page.
    /// The Australian states share one page (see `passportGroup`).
    var groupedCities: [CityLocation.Country: [CityLocation.City]] {
        Dictionary(grouping: cities.filter { !$0.isCampus }, by: { $0.country.passportGroup })
    }

    var allCampuses: [CityLocation.City] { cities.filter(\.isCampus) }

    /// Campuses with a stamp, sorted like the campus list
    var stampedCampuses: [CityLocation.City] {
        allCampuses.filter { isCityCompleted($0) }.sorted { $0.campusSortName < $1.campusSortName }
    }
    
    var sortedCountries: [CityLocation.Country] {
        groupedCities.keys.sorted { $0.passportName.localizedStandardCompare($1.passportName) == .orderedAscending }
    }
    
    var searchPrompt: String {
        NSLocalizedString("Search cities or countries", comment: "Passport: search field prompt")
    }

    var searchQuery: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isSearching: Bool { !searchQuery.isEmpty }

    /// A city matches by its own name, its country's, or its page's ("Australia")
    func matchesSearch(_ city: CityLocation.City) -> Bool {
        !isSearching
            || city.name.localizedCaseInsensitiveContains(searchQuery)
            || city.country.localizedName.localizedCaseInsensitiveContains(searchQuery)
            || city.country.passportName.localizedCaseInsensitiveContains(searchQuery)
    }

    func visibleCities(in country: CityLocation.Country) -> [CityLocation.City] {
        (groupedCities[country] ?? []).filter(matchesSearch)
    }

    var visibleCountries: [CityLocation.Country] {
        sortedCountries.filter { !visibleCities(in: $0).isEmpty }
    }

    /// While searching: every matching campus, stamped or not
    var campusesToShow: [CityLocation.City] {
        allCampuses.filter(matchesSearch).sorted { $0.campusSortName < $1.campusSortName }
    }

    var hasSearchResults: Bool { !visibleCountries.isEmpty || !campusesToShow.isEmpty }

    var completedCount: Int {
        cities.filter { !$0.isCampus && isCityCompleted($0) }.count
    }

    var cityCount: Int { cities.filter { !$0.isCampus }.count }
    
    func isCityCompleted(_ city: CityLocation.City) -> Bool {
        return !city.buildings.isEmpty && city.buildings.allSatisfy { progressManager.visitedIDs.contains($0.id) }
    }

    /// True if at least one city on this country's page is stamped
    func hasStamps(_ country: CityLocation.Country) -> Bool {
        (groupedCities[country] ?? []).contains { isCityCompleted($0) }
    }

    func isCountryComplete(_ country: CityLocation.Country) -> Bool {
        let citiesInCountry = groupedCities[country] ?? []
        return !citiesInCountry.isEmpty && citiesInCountry.allSatisfy { isCityCompleted($0) }
    }
}

// MARK: - SHARED COMPONENTS
struct MiniPassportStamp: View {
    let city: CityLocation.City
    let highContrast: Bool
    @Environment(\.colorScheme) var colorScheme
    @ScaledMetric(relativeTo: .title) private var sealSize: CGFloat = 40
    
    var body: some View {
        // Campus stamps use the school's color, like the full stamp
        let accent: Color = highContrast
            ? (colorScheme == .dark ? .white : .black)
            : (city.stampColor(darkMode: colorScheme == .dark) ?? DS.Palette.accent)
        let textColor: Color = highContrast ? (colorScheme == .dark ? .white : .black) : .primary

        VStack(spacing: DS.Space.s) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: sealSize))
                .foregroundColor(accent)
            // Serif like the full stamp; shrinks rather than breaking a name mid-word
            Text(city.displayName.uppercased())
                .font(.system(.caption, design: .serif).weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundColor(textColor)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(DS.Space.l)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                .fill(highContrast && colorScheme == .dark ? Color.black : Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                .stroke(accent, lineWidth: highContrast ? 3 : 1.5)
        )
        .rotationEffect(.degrees(highContrast ? 0 : -2))
        // One element: "PARIS, Stamped" rather than the seal and the name separately
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(city.displayName))
        .accessibilityValue(Text("Stamped"))
    }
}

/// A city not stamped yet: an empty dashed outline with the name, so a page of
/// mostly locked cities reads as blank pages waiting for ink, not a wall of gray boxes.
struct LockedStampView: View {
    let cityName: String
    let isHighContrast: Bool
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let fgColor: Color = isHighContrast ? (colorScheme == .dark ? .white : .black) : .secondary

        // .secondary is already a soft gray in both light and dark mode, so it's used at
        // full strength; fading it further made locked stamps vanish on a black page.
        VStack(spacing: DS.Space.xs) {
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundColor(fgColor)
            // Shrinks to fit rather than breaking a name mid-word ("COPEN-HAGEN")
            Text(cityName.uppercased())
                .font(.system(.caption, design: .serif).weight(.semibold))
                .foregroundColor(fgColor)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(DS.Space.l)
        // High contrast keeps a solid border; otherwise a light dashed one
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                .strokeBorder(
                    isHighContrast ? fgColor : Color.secondary.opacity(DS.Opacity.o60),
                    style: StrokeStyle(lineWidth: isHighContrast ? 2 : 1, dash: isHighContrast ? [] : [4, 3])
                )
        )
        // One element: the name, then that it isn't stamped (the lock icon isn't read)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(cityName))
        .accessibilityValue(Text("Not yet stamped"))
    }
}

struct ZoomedStampView: View {
    let city: CityLocation.City
    let passedHighContrast: Bool
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        let adaptiveBg = passedHighContrast ? (colorScheme == .dark ? Color.black : Color.white) : Color(.systemBackground)
        let adaptiveFg = passedHighContrast ? (colorScheme == .dark ? Color.white : Color.black) : DS.Palette.accent

        NavigationStack {
            ZStack {
                adaptiveBg.ignoresSafeArea()
                
                VStack {
                    Spacer()
                    PassportStampView(
                        cityName: city.name,
                        dateCompleted: "OFFICIAL",
                        funFact: city.details.funFact,
                        isHighContrast: passedHighContrast,
                        speaksDate: false
                    )
                    .padding(DS.Space.l)

                    // Shares the stamp as a picture with the App Store link
                    CityStampShareButton(city: city) {
                        Label("Share Achievement", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .foregroundStyle(passedHighContrast ? adaptiveBg : .white)
                            .padding(.vertical, DS.Space.l)
                            .padding(.horizontal, DS.Space.section)
                            .background(Capsule().fill(adaptiveFg))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, DS.Space.l)
                    Spacer()
                }
            }
            .navigationTitle(city.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                AppToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                        .fontWeight(passedHighContrast ? .black : .bold)
                        .foregroundColor(adaptiveFg)
                }
            }
            .toolbarBackground(adaptiveBg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}
