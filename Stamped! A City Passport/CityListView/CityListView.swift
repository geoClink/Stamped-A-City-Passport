//
//  SwiftUIView.swift
//  Stamped!
//
//  Created by George Clinkscales on 1/27/26.
//

import SwiftUI

extension EnvironmentValues {
    /// True when the whole window is wide (iPad, unfolded iPhone Duo). Screens inside a split
    /// view column read this instead of their own size class: on the unfolded Duo each column
    /// is compact, so the map opened as a half-screen sheet instead of full screen.
    @Entry var isWideWindow = false
}

// MARK: - CITY LIST VIEW
struct CityListView: View {
    
    @StateObject var viewModel = CityViewModel()
    @ObservedObject var progressManager = GlobalProgressManager.shared
    @EnvironmentObject var navManager: NavigationManager
    
    @Environment(\.horizontalSizeClass) var sizeClass
    @Environment(\.colorSchemeContrast) var systemContrast
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    @AppStorage("high_contrast_mode") var manualHighContrast = false
    @AppStorage("hasSeenPassportHint") var hasSeenPassportHint: Bool = false
    
    @State var expandedCountries: [CityLocation.Country: Bool] = [:]
    @State var expandedContinents: [CityLocation.Continent: Bool] = [:]
    @State var expandedCampusGroups: [CampusGroup.Kind: Bool] = [:]
    @State var isCampusSectionExpanded = false
    /// Which part of the world the home list shows: a continent's raw value, or "campuses"
    /// The city opened last, for home's "Continue in …" card
    @AppStorage("home_last_city") var lastCityName = ""
    @AppStorage("home_explore_filter") var exploreFilter = CityLocation.Continent.northAmerica.rawValue
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State var searchText = ""
    /// Results for `searchedText`, worked out shortly after typing stops
    @State private var searchResults: [MixedSearchResult] = []
    @State private var searchedText = ""
    /// True while the search field is active, even before anything is typed
    @State var isSearchActive = false
    @State var showingSettings = false
    @State var showingMyJourney = false
    @State var showingPassport = false
    @State var showingAchievements = false
    /// A themed set (films, stadiums) picked on a home card
    @State var selectedThemedSet: ThemedCollection.LandmarkSet?
    /// Cross the Bridge: the list of every bridge with a 3D crossing
    @State var showingBridges = false
    @State var showingWorldMap = false
    @State var showingMyTrips = false
    @State var showingCollegeList = false
    @ObservedObject var collegeList = CollegeListStore.shared
    @State var selectedCity: CityLocation.City?
    @State var columnVisibility = NavigationSplitViewVisibility.all
    
    var isHighContrast: Bool { manualHighContrast || systemContrast == .increased }
    @Environment(\.hasRoomForWideLayout) var hasRoomForWideLayout
    var brandColor: Color { isHighContrast ? .primary : Color.adventureOrange }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(selection: $selectedCity) {
                if searchText.isEmpty {
                    headerSection
                        // No side insets: the tiles and cards draw their own backgrounds, so the
                        // row's default inset made them sit ~16 pt further in than the search bar
                        // and the continent cards below
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    
                    exploreFilterBar
                        .listRowInsets(EdgeInsets(top: DS.Space.s, leading: 0, bottom: DS.Space.s, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)

                    if exploreFilter == Self.campusFilter {
                        campusSection
                    } else {
                        // One continent at a time, its countries shown open: a city is one tap away
                        ForEach(selectedContinentGroup?.countries ?? []) { countryGroup in
                            Section {
                                ForEach(countryGroup.cities) { city in
                                    cityRowWrapper(city: city)
                                }
                            } header: {
                                CountryHeaderLabel(country: countryGroup.id,
                                                   isMastered: viewModel.isCountryMastered(countryGroup.id),
                                                   isHighContrast: isHighContrast)
                            }
                        }
                    }
                    discoverSection
                        .listRowInsets(EdgeInsets(top: DS.Space.xl, leading: 0, bottom: DS.Space.l, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                } else {
                    let results = searchResults

                    if results.isEmpty && searchedText == searchText {
                        emptySearchContent
                    } else {
                        ForEach(results) { result in
                            #if os(macOS)
                            // Every landmark of a city shares that city's tag, so the Mac list would
                            // highlight all of them at once. Plain buttons select the city without that.
                            Button {
                                selectedCity = result.city
                                requestLandmark(of: result)
                            } label: {
                                searchResultRow(result)
                            }
                            .buttonStyle(.plain)
                            .selectionDisabled()
                            #else
                            NavigationLink(value: result.city) {
                                searchResultRow(result)
                            }
                            .tag(result.city)
                            .simultaneousGesture(TapGesture().onEnded {
                                DS.Haptics.play(.tap)
                                selectedCity = result.city
                                requestLandmark(of: result)
                                // iPad: the detail opens beside the list, so put the keyboard away
                                // and show the place in the sidebar (on iPhone the page pushes over it)
                                if horizontalSizeClass == .regular {
                                    finishSearch(showing: result.city)
                                }
                            })
                            #endif
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            // Same gap between every block on home (the system default is much larger)
            .listSectionSpacing(DS.Space.m)
            .disabled(!hasSeenPassportHint)
            .blur(radius: hasSeenPassportHint ? 0 : (isHighContrast ? 0 : 3))
            .safeAreaInset(edge: .bottom) {
                // Hidden while searching, so it never covers results or sits on the keyboard
                if hasSeenPassportHint && searchText.isEmpty && !isSearchActive {
                    passportFloatingButton
                        .padding(.vertical, DS.Space.s)
                        .background {
                            Rectangle()
                                .fill(.ultraThinMaterial)
                                .mask {
                                    LinearGradient(
                                        stops: [
                                            .init(color: .clear, location: 0),
                                            .init(color: .black, location: 0.2),
                                            .init(color: .black, location: 1.0)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                }
                                .ignoresSafeArea()
                        }
                }
            }
            .searchable(text: $searchText, isPresented: $isSearchActive, placement: .sidebarSearch, prompt: "Cities, Landmarks or Architects")
            // Search runs once typing pauses, not on every letter, so the keyboard keeps up
            .task(id: searchText) {
                if !searchText.isEmpty {
                    try? await Task.sleep(for: .milliseconds(150))
                    if Task.isCancelled { return }
                }
                searchResults = viewModel.filteredResults(query: searchText)
                searchedText = searchText
            }
            // Mac: the sidebar's own buttons skip the gray bezel; applied here, under the
            // toolbar, so the Settings and sidebar buttons keep the normal toolbar look
            .macContentButtonStyle()
            .toolbar { sidebarToolbar }
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 460)
            #else
            // iPad: wider than the system's ~320 pt default, so the four tiles' labels,
            // the filter chips and long campus names fit (iPhone shows one column and ignores it)
            .navigationSplitViewColumnWidth(min: 320, ideal: 375, max: 420)
            // A solid bar behind Settings and the search field once the list scrolls,
            // so city names don't show through between them
            .dsSolidTopScrollEdge()
            #endif
            // No bounce with Reduce Motion on
            .animation(reduceMotion ? nil : DS.Motion.snappy, value: searchText.isEmpty)

        } detail: {
            NavigationStack {
                if let city = selectedCity {
                    #if os(macOS)
                    // Mac: the 3D map fills the window, the city's details sit in an inspector
                    MacCityWorkspace(city: city)
                        .id(city.id)
                    #else
                    // CityDetailView scrolls by itself (wrapping it in a second ScrollView
                    // stopped the top bar from turning solid when the page scrolled)
                    CityDetailView(city: city)
                        .id(city.id)
                        .navigationBarBackButtonHidden(horizontalSizeClass == .regular)
                    #endif
                } else {
                    welcomePlaceholder
                }
            }
            .macContentButtonStyle()
        }
        // Mac: the sidebar toggle the split view adds gets the normal round toolbar button
        .macToolbarButtonStyle()
        .accentColor(brandColor)
        .fullScreenCover(isPresented: $showingSettings) { SettingsView() }
        #if os(macOS)
        // Mac: each of these opens in its own resizable window (MacPanelWindows), not a sheet
        .opensWindow(id: MacWindowID.myJourney, when: $showingMyJourney)
        .opensWindow(id: MacWindowID.achievements, when: $showingAchievements)
        .opensWindow(id: MacWindowID.worldMap, when: $showingWorldMap)
        .opensWindow(id: MacWindowID.collegeList, when: $showingCollegeList)
        .opensWindow(id: MacWindowID.myTrips, value: MyTripsWindowValue(), when: $showingMyTrips)
        #else
        .fullScreenCover(isPresented: $showingMyJourney) { MyJourneyView() }
        // `.page` makes the sheet much larger on iPad (the default form sheet is small);
        // on iPhone a sheet already fills the screen, so nothing changes there
        .sheet(isPresented: $showingAchievements) {
            AchievementsView()
                .presentationSizing(.page)
        }
        // The map: a sheet on iPhone, full screen on iPad (in a small sheet the legend covered it)
        .sheet(isPresented: presented($showingWorldMap, fullScreen: false)) { WorldMapView() }
        .fullScreenCover(isPresented: presented($showingWorldMap, fullScreen: true)) { WorldMapView() }
        // A sheet everywhere; on iPad the larger page size gives the list room
        .sheet(isPresented: $showingCollegeList) {
            CollegeListView(onOpenCampus: { campus in
                showingCollegeList = false
                selectedCity = campus
            })
            .presentationSizing(.page)
        }
        .sheet(isPresented: presented($showingMyTrips, fullScreen: false)) { MyTripsView() }
        .fullScreenCover(isPresented: presented($showingMyTrips, fullScreen: true)) { MyTripsView() }
        #endif
        .sheet(item: $selectedThemedSet) { set in
            ThemedSetSheet(set: set, isHighContrast: isHighContrast)
                #if !os(macOS)
                .presentationSizing(.page)
                #endif
        }
        .sheet(isPresented: $showingBridges) {
            BridgesSheet(isHighContrast: isHighContrast)
                #if !os(macOS)
                .presentationSizing(.page)
                #endif
        }
        .fullScreenCover(isPresented: $showingPassport) {
            PassportGalleryView(cities: viewModel.allCities)
        }
        // Menu commands from a panel window (Mac), which has no main window in front
        .onChange(of: selectedCity) { _, city in
            if let city { lastCityName = city.name }
        }
        .onChange(of: navManager.menuCommand) { _, command in
            guard let command else { return }
            navManager.menuCommand = nil
            handleMenuCommand(command)
        }
        // While this window is frontmost, the menu bar's commands act on it (AppCommands.swift).
        // Not while one of its own sheets is up (iPad), which would open behind it.
        .focusedSceneValue(\.mainWindowCommands, isShowingSheet ? nil : MainWindowCommands(perform: handleMenuCommand))
        .onChange(of: navManager.spotlightCity) { _, city in
            if let city { openRequestedCity(city) }
        }
        .onChange(of: navManager.passportRequested) { _, requested in
            if requested { openRequestedPassport() }
        }
        // A Siri or Shortcuts action can launch the app before this list is on screen
        .onAppear {
            if let city = navManager.spotlightCity { openRequestedCity(city) }
            if navManager.passportRequested { openRequestedPassport() }
        }
        .overlay {
            if !hasSeenPassportHint {
                onboardingOverlay
            }
        }
        // Last, so the sheets and full-screen covers above see it too
        .environment(\.isWideWindow, horizontalSizeClass == .regular)
    }

    // MARK: - Opening from outside the app

    /// A city from Spotlight, a website link, the Mac's College List window, or Siri / Shortcuts
    private func openRequestedCity(_ city: CityLocation.City) {
        // The passport covers the whole screen, so close it or the city opens out of sight
        showingPassport = false
        selectedCity = city
        // Clear it so opening the same city again still works
        navManager.spotlightCity = nil
    }

    /// The "Open My Passport" Siri / Shortcuts action
    private func openRequestedPassport() {
        showingPassport = true
        navManager.passportRequested = false
    }

    // MARK: - List Sections

    /// The Campuses filter: the student's College List first, then every campus,
    /// US campuses by conference and the rest by country.
    @ViewBuilder
    private var campusSection: some View {
        Section {
            collegeListRow
        }
        ForEach(viewModel.campusGroups) { group in
            campusGroupSection(group)
        }
    }

    // MARK: - Explore filter

    static let campusFilter = "campuses"

    private var selectedContinentGroup: ContinentGroup? {
        viewModel.groupedByContinent.first { $0.id.rawValue == exploreFilter }
            ?? viewModel.groupedByContinent.sorted { $0.id < $1.id }.first
    }

    /// A Campuses chip that always stays in view, then the continents as chips that scroll sideways.
    /// (Campuses used to be the last chip, hidden off the end of the row.)
    private var exploreFilterBar: some View {
        let continents = viewModel.groupedByContinent.map(\.id).sorted()
        let selected = exploreFilter == Self.campusFilter ? Self.campusFilter : (selectedContinentGroup?.id.rawValue ?? "")
        // At accessibility sizes Campuses gets its own line; side by side, both got cut off
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.s))
            : AnyLayout(HStackLayout(spacing: DS.Space.s))
        return layout {
            if !viewModel.campusGroups.isEmpty {
                filterChip(NSLocalizedString("Campuses", comment: "Home filter chip: show campuses instead of a continent's cities"),
                           systemImage: "graduationcap.fill",
                           isSelected: selected == Self.campusFilter) {
                    exploreFilter = Self.campusFilter
                }
            }
            // The continents are a menu, so none sit half cut off at the screen edge
            // (on the Mac the sidebar is narrow and a mouse can't swipe either)
            let current = continents.first { $0.rawValue == selected }
            Menu {
                ForEach(continents, id: \.self) { continent in
                    Button {
                        DS.Haptics.play(.tap)
                        withAnimation(DS.Motion.systemSnappy) { exploreFilter = continent.rawValue }
                    } label: {
                        if continent.rawValue == selected {
                            Label(continent.localizedName, systemImage: "checkmark")
                        } else {
                            Label(continent.localizedName, systemImage: continent.iconName)
                        }
                    }
                }
            } label: {
                // While Campuses is chosen, no continent is: say what the menu holds instead
                chipLabel(current?.localizedName
                            ?? NSLocalizedString("Continents", comment: "Home filter menu title while Campuses is chosen"),
                          systemImage: current?.iconName ?? "globe",
                          isSelected: current != nil, showsChevron: true)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            // Fills the rest of the row next to Campuses
            .frame(maxWidth: .infinity)
            .accessibilityLabel(NSLocalizedString("Continent", comment: "Home filter menu: pick which continent's cities to show"))
            .accessibilityValue(current?.localizedName ?? "")
        }
    }

    /// A city named by the On This Day card
    func openCity(named name: String) {
        guard let city = viewModel.allCities.first(where: { $0.name == name }) else { return }
        selectedCity = city
        finishSearch(showing: city)
    }

    /// Ends the search (keyboard down, list back to browsing) and switches the filter
    /// to the picked place's continent, or Campuses, so it shows highlighted in the sidebar.
    private func finishSearch(showing city: CityLocation.City) {
        isSearchActive = false
        searchText = ""
        exploreFilter = city.isCampus ? Self.campusFilter : city.country.continent.rawValue
    }

    /// The look shared by the Campuses chip and the continent menu
    private func chipLabel(_ title: String, systemImage: String, isSelected: Bool,
                           showsChevron: Bool = false) -> some View {
        HStack(spacing: DS.Space.s) {
            Image(systemName: systemImage)
                .font(.footnote)
                .foregroundStyle(isSelected ? AnyShapeStyle(isHighContrast ? Color(UIColor.systemBackground) : .white) : AnyShapeStyle(isHighContrast ? Color.primary : Color.adventureOrange))
                .accessibilityHidden(true)
            Text(title)
            if showsChevron {
                // The menu chip is stretched to fill its row: chevron at the far end
                Spacer(minLength: DS.Space.s)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .accessibilityHidden(true)
            }
        }
            .frame(maxWidth: showsChevron ? .infinity : nil, alignment: .leading)
            .font(.subheadline.weight(.semibold))
            .dsTextFit()
            .padding(.horizontal, DS.Space.l)
            .padding(.vertical, DS.Space.s)
            .foregroundStyle(isSelected ? (isHighContrast ? Color(UIColor.systemBackground) : .white) : .primary)
            .background(
                Capsule().fill(isSelected
                    ? (isHighContrast ? Color.primary : Color.adventureOrange)
                    : (isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground))
            )
            .overlay(Capsule().stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2))
            .contentShape(Capsule())
            .hoverEffect(.lift)
    }

    private func filterChip(_ title: String, systemImage: String, isSelected: Bool,
                            action: @escaping () -> Void) -> some View {
        // Its own button style, so only the tapped chip fires inside the List row
        Button {
            guard !isSelected else { return }
            DS.Haptics.play(.tap)
            withAnimation(DS.Motion.systemSnappy) { action() }
        } label: {
            chipLabel(title, systemImage: systemImage, isSelected: isSelected)
        }
        .buttonStyle(DSCardPressStyle(cornerRadius: DS.Radius.pill))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// First row of the Campuses filter: the schools a student is considering, and their road trip.
    private var collegeListRow: some View {
        Button {
            DS.Haptics.play(.tap)
            showingCollegeList = true
        } label: {
            HStack(spacing: DS.Space.m) {
                Image(systemName: "heart.fill")
                    .foregroundColor(isHighContrast ? .primary : brandColor)
                    .accessibilityHidden(true)
                Text(NSLocalizedString("My College List", comment: "City list: row that opens the user's list of campuses"))
                    .font(.subheadline.bold())
                    .foregroundColor(.primary)
                Spacer()
                if !collegeList.isEmpty {
                    Text("\(collegeList.campuses.count)")
                        .font(DS.Typography.data)
                        .foregroundColor(.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, DS.Space.s)
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
    }

    /// A landmark result opens that landmark's page once its city's page is up
    private func requestLandmark(of result: MixedSearchResult) {
        guard let id = result.buildingID else { return }
        NavigationManager.shared.landmarkRequest = LandmarkRequest(city: result.city, buildingID: id)
    }

    @ViewBuilder
    private func searchResultRow(_ result: MixedSearchResult) -> some View {
        HStack(spacing: DS.Space.l) {
            let iconName: String = {
                if result.subtitle.contains("Architect") { return "person.crop.circle.fill" }
                if result.isLandmark { return "mappin.and.ellipse" }
                return "building.2.fill"
            }()
            
            Image(systemName: iconName)
                .dsSymbolFont(DS.SymbolSize.medium, weight: .semibold)
                .foregroundColor(brandColor)
                .frame(width: DS.Size.s32, height: DS.Size.s32)
                .background(brandColor.opacity(DS.Opacity.o10))
                .clipShape(Circle())
                // The subtitle already says city, landmark or architect
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(result.title)
                    .font(.headline)
                    .fontWeight(isHighContrast ? .black : .semibold)
                    .foregroundColor(.primary)
                
                Text(result.subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, DS.Space.xs)
    }
}

// MARK: - Menu bar commands (Mac, and iPad with a keyboard)
extension CityListView {
    func handleMenuCommand(_ command: MenuCommand) {
        switch command {
        case .search:
            columnVisibility = .all
            isSearchActive = true
        case .passport: showingPassport = true
        case .myJourney: showingMyJourney = true
        case .myTrips: showingMyTrips = true
        case .worldMap: showingWorldMap = true
        case .achievements: showingAchievements = true
        case .collegeList: showingCollegeList = true
        case .settings: showingSettings = true
        case .newTrip:
            // My Trips opens and asks where; a city's name there offers that city's planner
            navManager.newTripRequested = true
            showingMyTrips = true
        case .nextCity: showCity(offsetBy: 1)
        case .previousCity: showCity(offsetBy: -1)
        }
    }

    /// True while this screen shows a sheet or full-screen cover (iPhone and iPad).
    /// On the Mac those screens are windows, and the flags turn straight back to false.
    var isShowingSheet: Bool {
        showingSettings || showingPassport || showingMyJourney || showingMyTrips
            || showingWorldMap || showingAchievements || showingCollegeList || showingBridges
    }

    /// The cities in the order the sidebar lists them now: the chosen continent's, or the campuses
    private var sidebarCities: [CityLocation.City] {
        if exploreFilter == Self.campusFilter {
            return viewModel.campusGroups.flatMap(\.campuses)
        }
        return selectedContinentGroup?.countries.flatMap(\.cities) ?? []
    }

    /// Next City / Previous City. Stops at the ends of the list; with no city
    /// (or one from search that isn't in the list) it starts from the top or bottom.
    private func showCity(offsetBy offset: Int) {
        let cities = sidebarCities
        guard !cities.isEmpty else { return }
        if let selectedCity, let index = cities.firstIndex(of: selectedCity) {
            let newIndex = min(max(index + offset, 0), cities.count - 1)
            self.selectedCity = cities[newIndex]
        } else {
            selectedCity = offset > 0 ? cities.first : cities.last
        }
    }
}
