//
//  CityDetailView.swift
//  Stamped
//
//  Created by George Clinkscales on 2/1/26.
//

import SwiftUI

struct CityDetailView: View {
    // MARK: - State & Settings
    @StateObject var viewModel: CityDetailViewModel
    @ObservedObject var soundManager = SoundManager.shared
    
    @Environment(\.colorSchemeContrast) var systemContrast
    @Environment(\.dismiss) var dismiss
    @Environment(\.horizontalSizeClass) var sizeClass
    @Environment(\.isWideWindow) private var isWideWindow
    
    @AppStorage("high_contrast_mode") var appHighContrast = false
    @AppStorage("reduce_motion") var reduceMotion = false
    /// The system Reduce Motion setting, honored alongside the app's own switch
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @AppStorage var highScore: Int
    
    @State private var showingQuiz = false
    @State private var showingFinalConfirmation = false
    @State private var showingCelebration = false
    @State private var showingMap = false
    @State private var showingExplore = false
    @State private var showingTripPlanner = false
    /// The trip the planner opens on, set by "Plan a Campus Visit". nil opens the trip list.
    @State private var tripPlannerTripID: String?
    @State private var resetType: CityDetailViewModel.ResetType = .none
    /// A landmark page opened by "Open a Landmark" or "What's Near Me"
    @State private var requestedBuilding: Building?
    @ObservedObject private var navManager = NavigationManager.shared
    @ObservedObject private var proximity = ProximityManager.shared
    @Environment(\.scenePhase) private var scenePhase
    /// Which part of the city page shows under the tiles; kept between cities
    @AppStorage("city_page_tab") private var selectedTab: CityPageTab = .landmarks

    /// The city page in three parts, so it isn't one very long scroll
    enum CityPageTab: String, CaseIterable, Identifiable {
        case landmarks, plan, local
        var id: String { rawValue }
        var title: String {
            switch self {
            case .landmarks: return NSLocalizedString("Landmarks", comment: "City page tab: the landmark list")
            case .plan: return NSLocalizedString("Plan", comment: "City page tab: itinerary, events, hotels and travel info")
            case .local: return NSLocalizedString("Local", comment: "City page tab: weather and nearby dining")
            }
        }
    }
    
    var isHighContrast: Bool { systemContrast == .increased || appHighContrast }
    var brandColor: Color { isHighContrast ? .primary : Color.adventureOrange }
    
    init(city: CityLocation.City) {
        _viewModel = StateObject(wrappedValue: CityDetailViewModel(city: city))
        self._highScore = AppStorage(wrappedValue: 0, "high_score_\(city.displayName)")
    }
    
    private var cityMap: some View {
        NavigationStack {
            CityMapView(
                buildings: viewModel.city.buildings,
                cityName: viewModel.city.name,
                viewModel: viewModel
            )
        }
    }

    /// One `showingMap` flag drives two presentations; each only "sees" it on its own size class.
    private func mapPresented(fullScreen: Bool) -> Binding<Bool> {
        Binding(
            get: { showingMap && isWideWindow == fullScreen },
            set: { showingMap = $0 }
        )
    }

    /// Same iPhone-sheet / iPad-full-screen split as the map.
    private func tripPlannerPresented(fullScreen: Bool) -> Binding<Bool> {
        Binding(
            get: { showingTripPlanner && isWideWindow == fullScreen },
            set: { showingTripPlanner = $0 }
        )
    }

    var body: some View {
        ScrollView {
            // Sections are separated by space, not divider lines (DS.Space.section)
            VStack(spacing: DS.Space.section) {
                CityHeroHeader(
                    city: viewModel.city,
                    progress: viewModel.progress,
                    isHighContrast: isHighContrast,
                    masteryTier: viewModel.getMastery(isHighContrast: isHighContrast).tier
                )
                
                CityActionTiles(tiles: actionTiles, isHighContrast: isHighContrast)
                    .dsPageMargin()

                PermissionBanner()
                #if !os(visionOS)
                if viewModel.city.isCampus {
                    CampusVisitSection(campus: viewModel.city, isHighContrast: isHighContrast)
                }
                #endif
                
                if viewModel.isCompleted {
                    PassportStampView(
                        cityName: viewModel.city.name,
                        dateCompleted: viewModel.completionDate,
                        funFact: viewModel.city.details.funFact,
                        isHighContrast: isHighContrast
                    )
                    .dsPageMargin()
                    .transition(reduceMotion || systemReduceMotion ? .opacity : .asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity))
                }
                
                Picker(NSLocalizedString("Section", comment: "City page: picker between Landmarks, Plan and Local"), selection: $selectedTab) {
                    ForEach(CityPageTab.allCases) { tab in
                        Text(tab.title).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .dsPageMargin()
                .onChange(of: selectedTab) { _, _ in DS.Haptics.play(.tap) }

                switch selectedTab {
                case .landmarks:
                    // Campuses only: the traditions scavenger hunt
                    if !viewModel.city.traditions.isEmpty {
                        CampusTraditionsSection(campus: viewModel.city, isHighContrast: isHighContrast)
                    }

                    // Campuses only: founding year and a few lines of history from Wikipedia
                    CampusHistorySection(campus: viewModel.city, isHighContrast: isHighContrast)

                    // Campuses only: where students live, eat, study and hang out
                    if !viewModel.city.studentLife.isEmpty {
                        StudentLifeSection(campus: viewModel.city, isHighContrast: isHighContrast)
                    }

                    LandmarkSection(viewModel: viewModel, isHighContrast: isHighContrast)

                    BuildingTimelineSection(
                        viewModel: viewModel,
                        buildings: viewModel.city.buildings,
                        visitedIDs: GlobalProgressManager.shared.visitedIDs,
                        isHighContrast: isHighContrast
                    )

                case .plan:
                    CityItineraryView(city: viewModel.city)

                    // Save for Offline: photos and Wikipedia text for flights and trips abroad
                    OfflineSaveSection(city: viewModel.city, isHighContrast: isHighContrast)

                    // US campuses only: College Scorecard facts (hidden while loading or without data)
                    CollegeFactsSection(campus: viewModel.city, isHighContrast: isHighContrast)

                    // Events — hidden when there are none
                    let events = TicketmasterService.shared
                    if events.isLoading || !events.events.isEmpty {
                        EventsSection(service: events, onRetry: {
                            Task { await TicketmasterService.shared.fetchEvents(cityName: viewModel.city.name, buildings: viewModel.city.buildings) }
                        }, isHighContrast: isHighContrast)
                    }

                    // The school's own calendar, or a city's library, museum or city hall calendar
                    // (hides itself when there's nothing)
                    if viewModel.city.eventFeed != nil {
                        CampusEventsSection(service: CampusEventsService.shared, campus: viewModel.city, isHighContrast: isHighContrast)
                    }

                    // Campuses only: home games, stadium photos, titles and the athletics site
                    GameDaySection(campus: viewModel.city, isHighContrast: isHighContrast)

                    TravelInfoSection(viewModel: viewModel, isHighContrast: isHighContrast)

                case .local:
                    // Weather — hidden when failed/empty so we don't advertise broken state
                    let weather = WeatherManager.shared
                    if weather.isLoading || !weather.temperature.isEmpty || weather.showsSetupError {
                        WeatherSection(weather: weather, onRetry: {
                            Task { await WeatherManager.shared.fetchWeather(cityName: viewModel.city.name, buildings: viewModel.city.buildings) }
                        }, isHighContrast: isHighContrast)
                    }

                    // Top Eats — hidden when failed so we don't show "Couldn't load"
                    let eats = FoursquareService.shared
                    if eats.isLoading || !eats.venues.isEmpty {
                        TopEatsSection(service: eats, cityName: viewModel.city.name, isHighContrast: isHighContrast)
                    }
                }
            }
            .padding(.top, DS.Space.s)
            .padding(.bottom, DS.Space.section)
            .dsContentWidth()
        }
        // Solid bar under the clock and top buttons once the page scrolls under them
        .dsSolidTopScrollEdge()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .background(isHighContrast ? Color(UIColor.systemBackground) : Color(UIColor.systemGroupedBackground))
        .refreshable {
            async let w: () = WeatherManager.shared.fetchWeather(
                cityName: viewModel.city.name,
                buildings: viewModel.city.buildings
            )
            async let e: () = TicketmasterService.shared.fetchEvents(
                cityName: viewModel.city.name,
                buildings: viewModel.city.buildings
            )
            async let f: () = FoursquareService.shared.fetchTopEats(
                cityName: viewModel.city.name,
                buildings: viewModel.city.buildings
            )
            async let c: () = CampusEventsService.shared.fetchEvents(for: viewModel.city)
            _ = await (w, e, f, c)
        }
        .onAppear {
            ProximityManager.shared.startMonitoring(
                buildings: viewModel.city.buildings,
                visitedIDs: GlobalProgressManager.shared.visitedIDs
            )
            Task {
                await WeatherManager.shared.fetchWeather(
                    cityName: viewModel.city.name,
                    buildings: viewModel.city.buildings
                )
            }
            Task {
                await FoursquareService.shared.fetchTopEats(
                    cityName: viewModel.city.name,
                    buildings: viewModel.city.buildings
                )
            }
            Task {
                await TicketmasterService.shared.fetchEvents(
                    cityName: viewModel.city.name,
                    buildings: viewModel.city.buildings
                )
            }
            Task {
                await CampusEventsService.shared.fetchEvents(for: viewModel.city)
            }
        }
        .onDisappear {
            ProximityManager.shared.stopMonitoring()
        }
        // Back from Settings: pick up a changed notification setting
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { ProximityManager.shared.refreshNotificationStatus() }
        }
        .sheet(item: $proximity.pendingPrompt) { ask in
            PermissionPromptSheet(ask: ask)
        }
        .onReceive(viewModel.$didJustComplete) { justCompleted in
            if justCompleted {
                // One-shot presentation for the celebration overlay
                DS.Haptics.play(.done)
                SoundManager.shared.playStampSound()
                showingCelebration = true
                // Reset the flag so it can fire again for future completions
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    viewModel.didJustComplete = false
                }
            }
        }
        .fullScreenCover(isPresented: $showingCelebration) {
            celebrationCover
        }
        #if os(macOS)
        // Mac: the quiz opens in its own window (MacPanelWindows), one per city
        .opensWindow(id: MacWindowID.quiz, value: viewModel.city, when: $showingQuiz)
        #else
        .fullScreenCover(isPresented: $showingQuiz) {
            NavigationStack {
                QuizView(buildings: viewModel.city.buildings, cityName: viewModel.city.name)
            }
        }
        #endif
        // iPhone: swipe-down sheet. iPad: full screen, since an iPad sheet is a small centered window.
        .sheet(isPresented: mapPresented(fullScreen: false)) { cityMap }
        .fullScreenCover(isPresented: mapPresented(fullScreen: true)) { cityMap }
        #if os(macOS)
        // Mac: the trip planner opens in its own window, on the chosen trip (Campus Visit) if there is one
        .opensWindow(id: MacWindowID.tripPlanner,
                     value: TripPlannerWindowValue(city: viewModel.city, tripID: tripPlannerTripID),
                     when: $showingTripPlanner)
        #else
        .sheet(isPresented: tripPlannerPresented(fullScreen: false)) { TripPlannerView(viewModel: viewModel, initialTripID: tripPlannerTripID) }
        .fullScreenCover(isPresented: tripPlannerPresented(fullScreen: true)) { TripPlannerView(viewModel: viewModel, initialTripID: tripPlannerTripID) }
        #endif
        #if os(iOS)
        .fullScreenCover(isPresented: $showingExplore) {
            CityExploreView(
                buildings: viewModel.city.buildings,
                visitedIDs: GlobalProgressManager.shared.visitedIDs,
                cityName: viewModel.city.name
            )
        }
        #endif
        .alert("Confirm Reset", isPresented: $showingFinalConfirmation) {
            Button("Yes, Reset", role: .destructive) { executeResetAction() }
            Button("Cancel", role: .cancel) { resetType = .none }
        } message: {
            Text(viewModel.getConfirmationMessage(for: resetType))
        }
        #if !os(macOS)
        // Siri and Shortcuts (Intents folder). The Mac's map handles these itself (CityMapView).
        .navigationDestination(item: $requestedBuilding) { building in
            BuildingDetailView(building: building, viewModel: viewModel)
        }
        .onChange(of: navManager.landmarkRequest) { _, _ in openRequestedLandmark() }
        .onChange(of: navManager.tourRequestCity) { _, _ in openRequestedTour() }
        // The action may have run before this city's page was on screen
        .onAppear {
            openRequestedLandmark()
            openRequestedTour()
        }
        #endif
    }

    // MARK: - Opening from Siri and Shortcuts

    /// Pushes the requested landmark's page, if it's in this city
    private func openRequestedLandmark() {
        guard let request = navManager.landmarkRequest, request.city == viewModel.city,
              let building = viewModel.city.buildings.first(where: { $0.id == request.buildingID })
        else { return }
        navManager.landmarkRequest = nil
        requestedBuilding = building
    }

    /// Opens the map for "Start a Walking Tour". The map clears the request when it starts the tour.
    private func openRequestedTour() {
        guard navManager.tourRequestCity == viewModel.city else { return }
        requestedBuilding = nil
        showingMap = true
    }
    
    // MARK: - Toolbar
    /// Quiz, Plan a Trip and (campuses) Campus Visit, shown as one row of tiles.
    private var actionTiles: [CityActionTile] {
        var tiles = [
            CityActionTile(
                id: "quiz",
                title: highScore == 10
                    ? NSLocalizedString("Quiz Mastered", comment: "City page tile: quiz with a perfect score")
                    : NSLocalizedString("Architecture Quiz", comment: "City page tile: start the quiz"),
                detail: highScore > 0
                    ? String(format: NSLocalizedString("Best %d/10", comment: "City page tile: best quiz score, e.g. Best 7/10"), highScore)
                    : NSLocalizedString("10 questions", comment: "City page tile: quiz length"),
                systemImage: highScore == 10 ? "medal.fill" : "doc.text.magnifyingglass",
                iconColor: highScore == 10 ? .yellow : .adventureOrange,
                accessibilityHint: NSLocalizedString("Double tap to start the quiz.", comment: "City page tile: VoiceOver hint"),
                action: { showingQuiz = true }
            ),
            CityActionTile(
                id: "trip",
                title: NSLocalizedString("Plan a Trip", comment: "City page tile: open the trip planner"),
                detail: NSLocalizedString("Day by day", comment: "City page tile: what the trip planner does"),
                systemImage: "suitcase.rolling.fill",
                accessibilityHint: NSLocalizedString("Plan your days, stop by stop.", comment: "City page tile: VoiceOver hint for Plan a Trip"),
                action: {
                    tripPlannerTripID = nil
                    showingTripPlanner = true
                }
            ),
        ]
        // Campuses only: a ready-made one-day walk of every landmark
        if viewModel.city.isCampus {
            let hasVisit = TripStore.shared.existingCampusVisit(for: viewModel.city) != nil
            tiles.append(CityActionTile(
                id: "visit",
                title: NSLocalizedString("Campus Visit", comment: "Campus page tile: the one-day walking tour of the campus"),
                detail: hasVisit
                    ? NSLocalizedString("Open your visit", comment: "Campus page tile: the campus visit trip already exists")
                    : String(format: NSLocalizedString("%d stops, 1 day", comment: "Campus page tile: e.g. 5 stops, 1 day"), viewModel.city.buildings.count),
                systemImage: "graduationcap.fill",
                accessibilityHint: NSLocalizedString("Opens a one-day walking trip of every landmark on campus.", comment: "Campus page: VoiceOver hint for the Plan a Campus Visit card"),
                action: {
                    tripPlannerTripID = TripStore.shared.campusVisitTrip(for: viewModel.city).id
                    showingTripPlanner = true
                }
            ))
        }
        return tiles
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        

        #if os(iOS)
        // Only show Explore for cities that have a bundled USDZ.
        if Bundle.main.url(forResource: viewModel.city.name.lowercased(), withExtension: "usdz") != nil {
            AppToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingExplore = true
                } label: {
                    Image(systemName: "globe")
                        .font(.title3)
                        .fontWeight(isHighContrast ? .black : .regular)
                        .foregroundColor(brandColor)
                }
                .accessibilityLabel("Explore \(viewModel.city.displayName) in AR")
                .accessibilityHint("Places a 3D city model in your space")
            }
        }
        #endif

        // Campuses only: add the school to My College List
        if viewModel.city.isCampus {
            AppToolbarItem(placement: .navigationBarTrailing) {
                CollegeListButton(campus: viewModel.city)
            }
        }

        AppToolbarItem(placement: .navigationBarTrailing) {
            Button {
                showingMap = true
            } label: {
                Image(systemName: "map")
                    .font(.title3)
                    .fontWeight(isHighContrast ? .black : .regular)
                    .foregroundColor(brandColor)
            }
            .accessibilityLabel("View \(viewModel.city.displayName) map")
            .accessibilityHint("Shows all landmarks on a map")
        }

        AppToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                Section("Report") {
                    if let url = reportCityURL() {
                        Link(destination: url) {
                            Label(LocalizedStringKey("cityDetail.menu.reportCityInfo"), systemImage: "flag")
                        }
                    }
                }
                Section("Reset Progress") {
                    Button(role: .destructive) { promptReset(.quiz) } label: { Label("Reset Quiz Score", systemImage: "arrow.counterclockwise") }
                    Button(role: .destructive) { promptReset(.passport) } label: { Label("Reset Stamps", systemImage: "person.badge.minus") }
                    Button(role: .destructive) { promptReset(.photos) } label: { Label("Reset Photos", systemImage: "photo.on.rectangle.angled") }
                    Button(role: .destructive) { promptReset(.everything) } label: { Label("Reset Everything", systemImage: "trash") }
                }
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.title2)
                    .fontWeight(isHighContrast ? .black : .regular)
                    .foregroundColor(brandColor)
                    .contentShape(Circle())
            }
            .accessibilityLabel("More options")
        }
    }
    
    // MARK: - Helpers
    private func promptReset(_ type: CityDetailViewModel.ResetType) {
        self.resetType = type
        self.showingFinalConfirmation = true
    }
    
    private func executeResetAction() {
        viewModel.resetProgress(for: resetType)
        if resetType == .everything || resetType == .quiz {
            highScore = 0
        }
        resetType = .none
    }

    private func reportCityURL() -> URL? {
        FeedbackMail.place(viewModel.city)
    }
}
