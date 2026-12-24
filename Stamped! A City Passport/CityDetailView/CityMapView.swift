//
//  CityMapView.swift
//  Stamped! A City Passport
//
//  Photoreal 3D map of a city's landmarks.
//  • Tap a pin to fly to it; a floating card shows quick actions and View Details.
//  • ◀ ▶ on the card steps through landmarks in walking order
//    (or through the trip's stops while touring a trip).
//  • Tour flies between every landmark automatically, or through one of your
//    trips day by day (each day's route first, then its stops in order).
//  • Filter by visited / stamped / want to visit / architectural style.
//  • Chips (Landmarks · Food · Coffee · Culture) show Apple Maps places; tap one
//    for Apple's place card and a Want to Visit button.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif
import MapKit

struct CityMapView: View {
    let buildings: [Building]
    let cityName: String
    /// Needed to stamp landmarks and open BuildingDetailView, like the landmark list does.
    @ObservedObject var viewModel: CityDetailViewModel
    /// Set when the map is opened from a trip's "Tour" button: that trip's tour starts on open.
    var tripToTour: String? = nil
    /// Set when the map is opened from the Bridges list's "Cross it": that bridge's crossing starts on open.
    var bridgeToCross: String? = nil
    /// False when the map is the Mac window's main view rather than a sheet, so there is nothing to close.
    var showsDoneButton = true

    // Watched live so pins and the card update the moment something is stamped or saved
    @ObservedObject private var progress = GlobalProgressManager.shared
    @ObservedObject private var tripStore = TripStore.shared
    /// For Siri and Shortcuts: "Start a Walking Tour", and on Mac "Open a Landmark"
    @ObservedObject private var navManager = NavigationManager.shared

    @State private var position: MapCameraPosition = .automatic
    @State private var selectedBuilding: Building?
    /// A place the user saved from Apple Maps search (only one card shows at a time).
    @State private var selectedPlace: CustomPlace?
    @State private var showingAddPlace = false
    /// The landmark or saved place being added to a trip, if the picker is open.
    @State private var addToTrip: AddToTripRequest?
    /// Website or ticket page shown inside the app.
    @State private var browserLink: BrowserLink?
    /// The building page currently pushed onto the map's navigation stack.
    @State private var detailBuilding: Building?
    /// onAppear also fires when coming Back from a building page; only frame the city the first time.
    @State private var hasFramedCity = false
    /// Pins are added only after the map's first camera has settled. With the 3D
    /// (realistic elevation) style, pins that are there from the start stay hidden
    /// until the map is moved by hand.
    @State private var mapIsReady = false

    @State private var filter: MapFilter = .all
    @State private var styleFilter: String?
    /// Which Apple Maps places to show alongside the landmarks (the chips at the top).
    @State private var category: MapCategory = .landmarks
    /// Live bike-share docks for the Bikes chip (pilot cities only).
    @State private var bikes = BikeShareStore()

    /// An Apple Maps place (restaurant, café, museum…) the user tapped on the map.
    @State private var selectedFeature: MapFeature?
    /// Its full details, once loaded; showing this opens Apple's place card.
    @State private var tappedApplePlace: TappedApplePlace?

    @State private var lookAroundScene: MKLookAroundScene?
    @State private var showingLookAround = false

    @State private var tourTask: Task<Void, Never>?
    /// The bridge being crossed in the 3D fly-across, for the banner
    @State private var crossingName: String?
    /// The trip being toured, when the Tour follows a trip instead of every landmark.
    @State private var touringTrip: Trip?
    /// "Day 2 · Stop 3 of 5" on the card while touring a trip.
    @State private var tripTourLabel: String?
    /// Which of the trip tour's steps the card is showing, so ◀ ▶ can move from it.
    @State private var tripTourStepIndex: Int?
    /// "Day 2 · Sat, Oct 24", shown at the top between days of a trip tour.
    @State private var tripTourDayBanner: String?
    /// The current day's walking route, drawn as a dashed line while touring a trip.
    @State private var tripTourLine: [CLLocationCoordinate2D] = []
    @State private var userLocation: CLLocation?
    /// Then & Now: an old map of the city (OpenHistoricalMap) faded over today's
    @State private var showsOldMap = false
    #if !os(visionOS)
    @State private var tourOfferPlace: TourOfferPlace?
    #endif
    @State private var oldMapYear = HistoricMap.defaultYear
    @State private var oldMapOpacity = 0.75
    /// Camera moves for the old map, which isn't driven by `position`
    @State private var oldMapCameraRequest: HistoricMapView.CameraRequest?
    /// The city's street sounds under the tour, named while they play
    @State private var citySound: CitySound?
    @State private var citySoundTask: Task<Void, Never>?
    @State private var citySoundLoop = CitySoundLoop()
    /// Turned off for this visit to the map with the speaker button
    @State private var citySoundMuted = false
    @AppStorage("is_sound_enabled") private var isSoundEnabled = true
    /// Old photos floated over their landmarks on the old map
    @State private var oldPhotos: [String: HistoricImage] = [:]
    /// The old photo opened large from the map, with its landmark's name
    @State private var viewedOldPhoto: HistoricImage?
    @State private var viewedOldPhotoName = ""
    /// Where the camera last stopped, and where each pin sat on screen then (for grouping pins that overlap).
    @State private var lastCamera: MapCamera?
    @State private var pinScreenPoints: [String: CGPoint] = [:]
    /// Bubbles start the size of a pin and grow with the text size, like the pins.
    @ScaledMetric(relativeTo: .callout) private var clusterSize: CGFloat = 32

    @AppStorage("haptics_enabled") private var hapticsEnabled = true
    /// Satellite photos (default) or the regular drawn map; remembered between launches.
    @AppStorage("map_uses_satellite") private var useSatellite = true
    /// The map key shows by itself once, then lives behind the "?" button
    @AppStorage("map_legend_seen") private var hasSeenMapLegend = false
    @State private var showingLegend = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    /// With Reduce Motion on, the camera jumps instead of flying and cards fade instead of sliding.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dismiss) private var dismiss

    // MARK: - Derived data

    private var mappableBuildings: [Building] {
        buildings.filter { $0.latitude != nil && $0.longitude != nil }
    }

    /// Landmarks that pass the current filter — these get pins, arrows and the tour.
    private var filteredBuildings: [Building] {
        mappableBuildings.filter { building in
            let passesFilter: Bool
            switch filter {
            case .all:        passesFilter = true
            case .notVisited: passesFilter = !progress.isVisited(building.id)
            case .stamped:    passesFilter = progress.isVisited(building.id)
            case .wishlist:   passesFilter = progress.isWishlisted(building.id)
            case .thenNow:    passesFilter = CampusArchivePhotos.hasPhotos(forBuildingID: building.id)
            }
            return passesFilter && (styleFilter == nil || building.buildingStyle == styleFilter)
        }
    }

    /// The user's own saved places in this city. They're wishlist items, so they
    /// only show for "All" and "Want to Visit", and not while a style is chosen.
    private var visibleCustomPlaces: [CustomPlace] {
        guard styleFilter == nil, filter == .all || filter == .wishlist else { return [] }
        return progress.customPlaces(in: cityName)
    }

    /// Changes whenever a different landmark or place is selected (drives Look Around loading).
    private var selectionKey: String? {
        selectedBuilding?.id ?? selectedPlace?.id
    }

    private var selectionCoordinate: CLLocationCoordinate2D? {
        if let building = selectedBuilding { return coordinate(of: building) }
        return selectedPlace?.coordinate
    }

    /// "Then & Now Photos" only shows for cities that have at least one bundled historic photo.
    private var availableFilters: [MapFilter] {
        let hasPhotos = mappableBuildings.contains { CampusArchivePhotos.hasPhotos(forBuildingID: $0.id) }
        return MapFilter.allCases.filter { $0 != .thenNow || hasPhotos }
    }

    private var styles: [String] {
        Set(mappableBuildings.compactMap(\.knownStyle)).sorted()
    }

    /// Middle of the city's landmarks. The median ignores one far-away landmark
    /// (an airport, say) that would drag an average off the city centre.
    private var cityCenter: CLLocationCoordinate2D? {
        guard !mappableBuildings.isEmpty else { return nil }
        let lats = mappableBuildings.map { $0.latitude! }.sorted()
        let lons = mappableBuildings.map { $0.longitude! }.sorted()
        return CLLocationCoordinate2D(latitude: lats[lats.count / 2], longitude: lons[lons.count / 2])
    }

    /// The user's location, but only if they're actually in this city (within 30 km).
    private var userLocationInCity: CLLocationCoordinate2D? {
        guard let user = userLocation?.coordinate, let center = cityCenter,
              distanceMeters(user, center) < 30_000 else { return nil }
        return user
    }

    /// Filtered landmarks in walking order: start nearest the user (or the city centre),
    /// then always hop to the closest landmark not yet visited on the route.
    private var route: [Building] {
        guard var current = userLocationInCity ?? cityCenter else { return [] }
        var remaining = filteredBuildings
        var ordered: [Building] = []
        while !remaining.isEmpty {
            let nextIndex = remaining.indices.min { a, b in
                distanceMeters(current, coordinate(of: remaining[a])) < distanceMeters(current, coordinate(of: remaining[b]))
            }!
            let next = remaining.remove(at: nextIndex)
            ordered.append(next)
            current = coordinate(of: next)
        }
        return ordered
    }

    /// The closest landmark the user hasn't stamped yet; its pin pulses.
    private var upNext: Building? {
        route.first { !progress.isVisited($0.id) }
    }

    private var isTouring: Bool { tourTask != nil }

    /// Cards slide up from the bottom, or just fade in with Reduce Motion.
    private var cardTransition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
    }

    /// The camera's fly-to animation, or none (an instant jump) with Reduce Motion.
    private func cameraAnimation(duration: Double) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: duration)
    }

    private var cityTrips: [Trip] { tripStore.trips(in: cityName) }

    // MARK: - Body

    var body: some View {
        currentMap
        .overlay(alignment: .top) {
            if let crossingName {
                HStack(spacing: DS.Space.s) {
                    Image(systemName: "car.side.fill").accessibilityHidden(true)
                    Text("Crossing \(crossingName)").font(.subheadline.weight(.semibold)).dsTextFit()
                    Button("Stop") { stopTour() }
                        .font(.subheadline.weight(.bold))
                }
                .padding(.horizontal, DS.Space.m)
                .padding(.vertical, DS.Space.s)
                .background(.regularMaterial, in: Capsule())
                .padding(.top, DS.Space.s)
                .transition(.opacity)
            }
        }
        // Orange, not system blue, for Apple's own map controls (the 2D/3D toggle, the compass)
        .tint(.adventureOrange)
        .navigationTitle(mapTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .onAppear {
            guard !hasFramedCity else { return }
            hasFramedCity = true
            userLocation = currentLocationIfAllowed()
            fitCamera()
            // Opened from a trip's Tour button: give the city a moment to appear, then start
            if let tripID = tripToTour, let trip = tripStore.trip(withID: tripID) {
                Task {
                    try? await Task.sleep(for: .seconds(1))
                    startTour(of: trip)
                }
            }
            // Opened from the Bridges list: let the city appear, then drive across
            if let bridgeID = bridgeToCross,
               let bridge = buildings.first(where: { $0.id == bridgeID }),
               let crossing = BridgeCrossing.crossing(for: bridgeID) {
                Task {
                    try? await Task.sleep(for: .seconds(1))
                    cross(crossing, of: bridge)
                }
            }
            startRequestedTour()
            #if os(macOS)
            openRequestedLandmark()
            #endif
        }
        .onChange(of: navManager.tourRequestCity) { _, _ in startRequestedTour() }
        #if os(macOS)
        .onChange(of: navManager.landmarkRequest) { _, _ in openRequestedLandmark() }
        #endif
        .onDisappear { stopTour() }
        .onChange(of: position) { _, newPosition in moveOldMap(to: newPosition) }
        // Back to today's map, looking at the same spot
        .onChange(of: showsOldMap) { _, isOn in
            if !isOn, let lastCamera { position = .camera(lastCamera) }
        }
        .task(id: showsOldMap) { if showsOldMap { await loadOldPhotos() } }
        // Bike counts refresh about once a minute while the Bikes chip is on
        .task(id: category) {
            while category == .bikes && !Task.isCancelled {
                await bikes.refresh(cityName: cityName)
                try? await Task.sleep(for: .seconds(60))
            }
        }
        .overlay(alignment: .bottom) {
            if let building = selectedBuilding {
                MapLandmarkCard(
                    building: building,
                    isVisited: progress.isVisited(building.id),
                    isWishlisted: progress.isWishlisted(building.id),
                    lookAroundScene: lookAroundScene,
                    stopLabel: stopLabel(for: building),
                    reduceTransparency: reduceTransparency,
                    onStamp: { stamp(building) },
                    onWishlist: { toggleWishlist(building) },
                    onLookAround: { showingLookAround = true },
                    onPrevious: { step(by: -1) },
                    onNext: { step(by: 1) },
                    onViewDetails: {
                        stopTour()
                        detailBuilding = building
                    },
                    onOpenTickets: { browserLink = BrowserLink(url: $0) },
                    onAddToTrip: {
                        stopTour()
                        addToTrip = AddToTripRequest(stop: .landmark(buildingID: building.id), name: building.name)
                    },
                    onCrossBridge: BridgeCrossing.crossing(for: building.id).map { crossing in
                        { cross(crossing, of: building) }
                    },
                    onClose: {
                        stopTour()
                        selectedBuilding = nil
                    }
                )
                .padding(.horizontal, DS.Space.m)
                .padding(.bottom, DS.Space.s)
                .transition(cardTransition)
            } else if let place = selectedPlace {
                CustomPlaceCard(
                    place: place,
                    hasLookAround: lookAroundScene != nil,
                    reduceTransparency: reduceTransparency,
                    onLookAround: { showingLookAround = true },
                    onOpenWebPage: { browserLink = BrowserLink(url: $0) },
                    onAddToTrip: {
                        addToTrip = AddToTripRequest(stop: .place(placeID: place.id), name: place.name)
                    },
                    onRemove: {
                        withAnimation(DS.Motion.standard) { progress.removeCustomPlace(place.id) }
                        selectedPlace = nil
                    },
                    onClose: { selectedPlace = nil }
                )
                .padding(.horizontal, DS.Space.m)
                .padding(.bottom, DS.Space.s)
                .transition(cardTransition)
            } else {
                #if os(macOS)
                // On Mac the compass and pitch toggle sit in the bottom-right corner, so
                // the key goes bottom-left, just above the Apple Maps legal text
                legendButton
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.bottom, (DS.Space.section + DS.Space.xs))
                #else
                legendButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding()
                #endif
            }
        }
        .overlay(alignment: .top) {
            if filteredBuildings.isEmpty && category == .landmarks {
                Text("No landmarks match this filter")
                    .font(.subheadline.bold())
                    .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.m)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.top, DS.Space.m)
            }
        }
        .overlay(alignment: .top) {
            if let banner = tripTourDayBanner {
                VStack(spacing: DS.Space.xxs) {
                    Text(touringTrip?.name ?? "")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(banner)
                        .font(.title3.bold())
                }
                .padding(.horizontal, (DS.Space.gutter + DS.Space.xxs))
                .padding(.vertical, DS.Space.m)
                .background(.regularMaterial, in: Capsule())
                .padding(.top, DS.Space.m)
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
        }
        // Category chips sit above the map, like Apple Maps; the compass moves down to make room
        .safeAreaInset(edge: .top, spacing: DS.Space.none) {
            topBar
        }
        .animation(DS.Motion.Spring.d35, value: selectionKey)
        // Fetch street-level imagery for the selected landmark or place, if Apple has it
        .task(id: selectionKey) {
            lookAroundScene = nil
            guard let target = selectionCoordinate else { return }
            lookAroundScene = await LandmarkLookAround.scene(
                named: selectedBuilding?.name ?? selectedPlace?.name, at: target)
        }
        // Tapped an Apple Maps place: close any Stamped card and load the place's details
        #if os(iOS)
        .task(id: selectedFeature) {
            guard let feature = selectedFeature else { return }
            stopTour()
            selectedBuilding = nil
            selectedPlace = nil
            guard let mapItem = try? await MKMapItemRequest(feature: feature).mapItem else {
                selectedFeature = nil
                return
            }
            tappedApplePlace = TappedApplePlace(mapItem: mapItem)
        }
        #endif
        .sheet(item: $tappedApplePlace, onDismiss: { selectedFeature = nil }) { place in
            ApplePlaceSheet(mapItem: place.mapItem, cityName: cityName)
        }
        #if !os(visionOS)
        .sheet(item: $tourOfferPlace) { place in
            TourOfferSheet(place: place.name)
        }
        #endif
        .sheet(isPresented: $showingAddPlace) {
            if let center = cityCenter {
                // A search with a long list of results: a big sheet on iPad
                AddPlaceSheet(cityName: cityName, cityCenter: center)
                    .dsLargeSheet()
            }
        }
        #if os(macOS)
        // Mac: Look Around inside an app shows a still picture (it can't be moved), so the
        // button opens the landmark in Apple Maps, where Look Around works
        .onChange(of: showingLookAround) { _, show in
            guard show, let target = selectionCoordinate else { return }
            showingLookAround = false
            LandmarkLookAround.openInAppleMaps(name: selectedBuilding?.name ?? selectedPlace?.name, at: target)
        }
        #else
        .fullScreenCover(isPresented: $showingLookAround) {
            if let scene = lookAroundScene {
                ZStack(alignment: .topTrailing) {
                    LookAroundPreviewWrapper(scene: scene)
                        .ignoresSafeArea()
                    Button("Done") { showingLookAround = false }
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.s)
                        .background(.regularMaterial, in: Capsule())
                        .padding()
                }
            }
        }
        #endif
        .sheet(item: $addToTrip) { request in
            AddToTripSheet(cityName: cityName, stop: request.stop, stopName: request.name)
        }
        .inAppBrowser(item: $browserLink)
        .navigationDestination(item: $detailBuilding) { building in
            BuildingDetailView(building: building, viewModel: viewModel)
        }
    }

    // MARK: - Map

    @ViewBuilder
    private var currentMap: some View {
        if showsOldMap, let lastCamera {
            oldMap(startingAt: lastCamera)
        } else {
            MapReader { proxy in map(proxy) }
        }
    }

    /// Under the chips while Bikes is on: zoom in, data unavailable, or where the counts come from.
    private var bikesNote: some View {
        Group {
            if !bikesZoomedIn {
                Label("Zoom in to see bikes", systemImage: "plus.magnifyingglass")
            } else if bikes.failed && bikes.stations.isEmpty {
                Label("Bike data isn't available right now", systemImage: "exclamationmark.triangle")
            } else {
                // The counts are the operator's own live feed, so say so and that they can change
                Label("Live from the bike operator · may change", systemImage: "dot.radiowaves.left.and.right")
            }
        }
        .font(.footnote.weight(.semibold))
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, DS.Space.s)
        .background(Capsule().fill(.regularMaterial))
        .transition(.opacity)
    }

    /// True once the camera is close enough (about street level) for bike docks to be readable.
    private var bikesZoomedIn: Bool {
        (lastCamera?.distance ?? .infinity) <= 4_000
    }

    /// Every chip, with Bikes only in cities that have a live bike-share feed.
    private var chipCategories: [MapCategory] {
        MapCategory.allCases.filter { $0 != .bikes || BikeShare.isAvailable(in: cityName) }
    }

    /// The category chips, or the year and fade controls while the old map is on, and
    /// the name of the sound playing under a tour
    @ViewBuilder
    private var topBar: some View {
        VStack(spacing: DS.Space.s) {
            if showsOldMap {
                HistoricMapControls(year: $oldMapYear, opacity: $oldMapOpacity,
                                    showsPhotoCredit: !oldPhotos.isEmpty)
            } else {
                MapCategoryChips(selection: $category, categories: chipCategories)
            }
            if category == .bikes && !showsOldMap {
                bikesNote
            }
            if let citySound { citySoundCredit(citySound) }
        }
    }

    /// The same city with an old map on top, and the landmark and saved-place pins.
    /// SwiftUI's Map can't draw tile overlays (see HistoricMap.swift).
    private func oldMap(startingAt camera: MapCamera) -> some View {
        let landmarkPins = filteredBuildings.map { building in
            let visited = progress.isVisited(building.id)
            return HistoricMapView.Pin(
                id: building.id, title: building.displayName, coordinate: coordinate(of: building),
                systemImage: visited ? "checkmark" : "building.columns",
                color: visited ? .orange : .gray,
                photoURL: oldPhotos[building.id]?.thumbnailURL)
        }
        let places = progress.customPlaces(in: cityName)
        let placePins = places.map { place in
            HistoricMapView.Pin(id: "place:\(place.id)", title: place.name, coordinate: place.coordinate,
                                systemImage: CustomPlace.icon(forCategory: place.category), color: .systemPink)
        }
        return HistoricMapView(
            year: oldMapYear,
            opacity: oldMapOpacity,
            pins: landmarkPins + placePins,
            initialCamera: camera,
            cameraRequest: oldMapCameraRequest,
            onSelectPin: { id in
                stopTour()
                if let building = filteredBuildings.first(where: { $0.id == id }) {
                    flyTo(building)
                } else if let place = places.first(where: { "place:\($0.id)" == id }) {
                    flyTo(place)
                }
            },
            onSelectPhoto: { id in
                viewedOldPhotoName = filteredBuildings.first { $0.id == id }?.name ?? ""
                viewedOldPhoto = oldPhotos[id]
            },
            onCameraChange: { lastCamera = $0 }
        )
        .ignoresSafeArea(edges: .bottom)
        .sheet(item: $viewedOldPhoto) { image in
            HistoricImageViewer(image: image, buildingName: viewedOldPhotoName)
                .dsPhotoSheet()
        }
    }

    /// `position` only drives SwiftUI's Map, so the old map is told of each move
    private func moveOldMap(to newPosition: MapCameraPosition) {
        guard showsOldMap else { return }
        var camera = newPosition.camera
        if camera == nil, let rect = newPosition.rect {
            // A whole day's route: far enough back to see the box from above
            let center = MKMapPoint(x: rect.midX, y: rect.midY).coordinate
            let metres = max(rect.width, rect.height) / MKMapPointsPerMeterAtLatitude(center.latitude)
            camera = MapCamera(centerCoordinate: center, distance: metres * 1.6)
        }
        guard let camera else { return }
        oldMapCameraRequest = HistoricMapView.CameraRequest(camera: camera, animated: !reduceMotion)
    }

    private func citySoundCredit(_ sound: CitySound) -> some View {
        HStack(spacing: DS.Space.s) {
            Text("Sound: \(sound.name) by \(sound.author), CC0, Freesound")
                .font(.caption2)
                .lineLimit(2)
            Button {
                citySoundMuted = true
                stopCitySound()
            } label: {
                Image(systemName: "speaker.slash.fill").font(.caption)
            }
            .accessibilityLabel(Text("Turn Off City Sounds"))
        }
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, DS.Space.s)
        .background(.regularMaterial, in: Capsule())
        .padding(.horizontal, DS.Space.m)
    }

    /// One old photo per landmark (see OldPhotoSources), fetched one at a time so the
    /// archives aren't flooded. The map has no room for each author's name, so only
    /// photos that need none are floated here.
    private func loadOldPhotos() async {
        for building in mappableBuildings where oldPhotos[building.id] == nil {
            guard !Task.isCancelled else { return }
            let images = await OldPhotoSources.photos(for: building, cityName: cityName)
            if let photo = images.first(where: OldPhotoSources.needsNoCredit) {
                oldPhotos[building.id] = photo
            }
        }
    }

    /// A CC0 street ambience under the tour, when there's a Freesound key
    private func startCitySound() {
        guard isSoundEnabled, !citySoundMuted else { return }
        citySoundTask?.cancel()
        citySoundTask = Task { @MainActor in
            guard let sound = await CitySoundService.shared.sound(for: cityName),
                  let file = await CitySoundService.shared.localFile(for: sound),
                  !Task.isCancelled else { return }
            citySoundLoop.play(file)
            citySound = sound
        }
    }

    private func stopCitySound() {
        citySoundTask?.cancel()
        citySoundTask = nil
        citySoundLoop.stop()
        citySound = nil
    }

    private func map(_ proxy: MapProxy) -> some View {
        mapBase
        // Satellite photos draped over Apple's 3D city scans (the same data as Flyover).
        // Cities without 3D coverage fall back to flat satellite imagery automatically.
        // Each category chip decides which Apple Maps places are drawn (see MapCategory).
        .mapStyle(category.mapStyle(satellite: useSatellite))
        .mapControls {
            MapCompass()
            MapPitchToggle()
        }
        // Regroup overlapping pins once the camera stops, and when pins come or go
        .onMapCameraChange(frequency: .onEnd) { context in
            lastCamera = context.camera
            pinScreenPoints = screenPoints(proxy)
            // Add the pins a moment after the first settled camera: the 3D map also drops
            // pins added in the same update, or even on the next turn of the main loop.
            if !mapIsReady {
                Task {
                    try? await Task.sleep(for: .milliseconds(300))
                    mapIsReady = true
                }
            }
        }
        .onChange(of: pinItems.map(\.id)) {
            pinScreenPoints = screenPoints(proxy)
        }
    }

    @ViewBuilder
    private var mapBase: some View {
        #if os(macOS)
        // MapKit can't select Apple's own places on the Mac (MapFeature isn't Hashable there),
        // so only our own pins and saved places are tappable.
        Map(position: $position) { mapContent }
        #else
        // `selection` lets the user tap Apple's own places. Our landmark pins
        // handle their own taps, so they're unaffected.
        Map(position: $position, selection: $selectedFeature) { mapContent }
        #endif
    }

    @MapContentBuilder
    private var mapContent: some MapContent {
        if tripTourLine.count > 1 {
            MapPolyline(coordinates: tripTourLine)
                .stroke(Color.adventureOrange, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [8, 6]))
        }
        ForEach(mapIsReady ? pinClusters : []) { cluster in
            if cluster.isCluster {
                Annotation("", coordinate: cluster.coordinate, anchor: .center) {
                    clusterBubble(for: cluster)
                        .onTapGesture {
                            stopTour()
                            zoom(into: cluster)
                        }
                }
                .annotationTitles(.hidden)
            } else {
                switch cluster.items[0] {
                case .landmark(let building): landmarkAnnotation(building)
                case .place(let place):       placeAnnotation(place)
                }
            }
        }
        // Docks only at street level: zoomed out, dozens of them pile into one unreadable blob
        if category == .bikes, bikesZoomedIn, let camera = lastCamera {
            ForEach(bikes.nearest(to: camera.centerCoordinate, withinMeters: max(400, camera.distance * 0.6))) { station in
                Annotation(station.name, coordinate: station.coordinate, anchor: .center) {
                    BikeDockPin(station: station)
                }
                .annotationTitles(.hidden)
            }
        }
        if userLocationInCity != nil {
            UserAnnotation()
        }
    }

    // MARK: - Pins

    /// Every landmark and saved place that gets a pin, before any grouping.
    private var pinItems: [CityMapItem] {
        filteredBuildings.map(CityMapItem.landmark) + visibleCustomPlaces.map(CityMapItem.place)
    }

    /// Pins grouped into numbered bubbles where they'd overlap. The selected landmark
    /// or place always keeps its own pin, so its card never points at a bubble.
    private var pinClusters: [MapCluster<CityMapItem>] {
        let selectedID = selectedBuilding.map { CityMapItem.landmark($0).id } ?? selectedPlace.map { CityMapItem.place($0).id }
        let items = pinItems
        var result = MapClusterer.clusters(
            of: items.filter { $0.id != selectedID },
            coordinateOf: \.coordinate,
            screenPoints: pinScreenPoints,
            // Group any closer than a pin and a bit. Pins grow with the text size, so this does too:
            // a fixed distance let large pins cover each other and the bubbles' numbers
            radius: clusterSize * 1.25
        )
        if let selected = items.first(where: { $0.id == selectedID }) {
            result.append(MapCluster(items: [selected], coordinate: selected.coordinate))
        }
        return result
    }

    /// Below this camera distance (metres) nothing is grouped: a landmark's swoop
    /// and the tour fly in to 700 m, and there every pin should show on its own.
    private static let clusteringMinimumDistance: CLLocationDistance = 800

    private func screenPoints(_ proxy: MapProxy) -> [String: CGPoint] {
        MapClusterer.screenPoints(
            of: pinItems,
            coordinateOf: \.coordinate,
            proxy: proxy,
            camera: lastCamera,
            minimumDistance: Self.clusteringMinimumDistance
        )
    }

    /// Orange once any landmark in it is stamped, pink when it's only saved places,
    /// grey otherwise: the same colours as the pins it stands for.
    private func clusterBubble(for cluster: MapCluster<CityMapItem>) -> some View {
        let anyStamped = cluster.items.contains {
            if case .landmark(let building) = $0 { return progress.isVisited(building.id) }
            return false
        }
        let onlySavedPlaces = cluster.items.allSatisfy {
            if case .place = $0 { return true }
            return false
        }
        let fill = anyStamped ? Color.adventureOrange
            : onlySavedPlaces ? DS.Palette.wishlist
            : Color(UIColor.systemGray3)
        return MapClusterBubble(count: cluster.items.count, fill: fill, baseDiameter: clusterSize)
    }

    /// Tapping a bubble flies in until its pins come apart, keeping the 3D tilt.
    private func zoom(into cluster: MapCluster<CityMapItem>) {
        let camera = cluster.zoomCamera(
            coordinateOf: \.coordinate,
            minimumDistance: 500,
            heading: lastCamera?.heading ?? 0,
            pitch: 60
        )
        withAnimation(cameraAnimation(duration: 1.2)) {
            position = .camera(camera)
        }
    }

    @MapContentBuilder
    private func landmarkAnnotation(_ building: Building) -> some MapContent {
        let isVisited = progress.isVisited(building.id)
        // Worked out once: `upNext` walks the whole route
        let isUpNext = building.id == upNext?.id
        Annotation(building.displayName, coordinate: coordinate(of: building), anchor: .bottom) {
            PinView(
                isVisited: isVisited,
                isWishlisted: progress.isWishlisted(building.id),
                isUpNext: isUpNext,
                isSelected: building.id == selectedBuilding?.id
            )
            .onTapGesture {
                stopTour()
                flyTo(building)
            }
            .accessibilityLabel(isVisited ? "\(building.displayName), stamped" : "\(building.displayName), not yet visited")
            .accessibilityValue(pinAccessibilityValue(for: building, isUpNext: isUpNext))
            .accessibilityHint("Shows this landmark's card")
            .accessibilityAddTraits(building.id == selectedBuilding?.id ? [.isButton, .isSelected] : .isButton)
        }
    }

    /// The pin states VoiceOver reads after the name: the heart badge and the pulsing "up next" ring.
    private func pinAccessibilityValue(for building: Building, isUpNext: Bool) -> Text {
        let isWishlisted = progress.isWishlisted(building.id)
        switch (isWishlisted, isUpNext) {
        case (true, true):   return Text("Want to Visit, up next")
        case (true, false):  return Text("Want to Visit")
        case (false, true):  return Text("Up next")
        case (false, false): return Text(verbatim: "")
        }
    }

    @MapContentBuilder
    private func placeAnnotation(_ place: CustomPlace) -> some MapContent {
        Annotation(place.name, coordinate: place.coordinate, anchor: .bottom) {
            CustomPlacePin(category: place.category, isSelected: place.id == selectedPlace?.id)
                .onTapGesture {
                    stopTour()
                    flyTo(place)
                }
                .accessibilityLabel("\(place.name), your saved place")
                .accessibilityAddTraits(place.id == selectedPlace?.id ? [.isButton, .isSelected] : .isButton)
        }
    }

    // MARK: - Toolbar

    /// "Michigan State" rather than "Michigan State University Map", so the title fits between the buttons.
    private var mapTitle: String {
        guard let city = CityLocation.City(rawValue: cityName), city.isCampus else { return cityName }
        return city.campusVisitShortName
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // Swiping down pans the map instead of closing it, so every device gets a Done button
        if showsDoneButton {
            AppToolbarItem(placement: .cancellationAction) {
                Button("Done") {
                    stopTour()
                    dismiss()
                }
                .closesWithCommandW()
            }
        }
        // Filters, Add a Place and the satellite switch share one menu, so the title has room
        AppToolbarItem(placement: .topBarTrailing) {
            Menu {
                Picker("Show", selection: $filter) {
                    ForEach(availableFilters) { option in
                        Label(option.title, systemImage: option.icon).tag(option)
                    }
                }
                if styles.count > 1 {
                    Picker("Style", selection: $styleFilter) {
                        Text("All Styles").tag(String?.none)
                        ForEach(styles, id: \.self) { style in
                            Text(style).tag(String?.some(style))
                        }
                    }
                    .pickerStyle(.menu)
                }
                Section {
                    // Then & Now: fade an old map of the city over today's (and the tour becomes a Time Walk)
                    if HistoricMap.hasOldMap(cityName) {
                        Toggle(isOn: $showsOldMap) {
                            Label("Then & Now", systemImage: "clock.arrow.circlepath")
                        }
                        .disabled(lastCamera == nil)
                    } else {
                        Text("No old map for this city yet")
                    }
                    Button {
                        useSatellite.toggle()
                    } label: {
                        Label(useSatellite ? "Show Map View" : "Show Satellite View",
                              systemImage: useSatellite ? "map" : "globe.americas.fill")
                    }
                    Button {
                        stopTour()
                        showingAddPlace = true
                    } label: {
                        Label("Add a Place", systemImage: "plus")
                    }
                }
            } label: {
                Image(systemName: filter == .all && styleFilter == nil
                      ? "line.3.horizontal.decrease.circle"
                      : "line.3.horizontal.decrease.circle.fill")
            }
            .accessibilityLabel("Map options")
            .accessibilityValue(filter == .all && styleFilter == nil ? Text(verbatim: "") : Text("Filter on"))
            .accessibilityHint("Filter landmarks, switch to satellite view or add a place")
        }
        AppToolbarItem(placement: .topBarTrailing) {
            if isTouring {
                Button {
                    stopTour()
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                        .labelStyle(.titleAndIcon)
                }
                .accessibilityHint("Stops the guided tour")
            } else if cityTrips.isEmpty {
                Button {
                    startTour()
                } label: {
                    tourLabel
                }
                .disabled(route.isEmpty)
                .accessibilityHint("Flies between every landmark automatically")
            } else {
                // With trips planned, Tour asks what to fly through
                Menu {
                    Button("All Landmarks", systemImage: "building.2") { startTour() }
                        .disabled(route.isEmpty)
                    Section("Your Trips") {
                        ForEach(cityTrips) { trip in
                            Button(trip.name, systemImage: "suitcase.rolling") { startTour(of: trip) }
                                .disabled(tourSteps(for: trip).isEmpty)
                        }
                    }
                } label: {
                    tourLabel
                }
                .accessibilityHint("Choose every landmark or one of your trips to tour")
            }
        }
    }

    /// With the old map on, the tour is a time walk: each stop in its own year
    @ViewBuilder
    private var tourLabel: some View {
        if showsOldMap {
            Label("Time Walk", systemImage: "figure.walk.motion")
                .labelStyle(.titleAndIcon)
        } else {
            Label("Tour", systemImage: "play.fill")
                .labelStyle(.titleAndIcon)
        }
    }

    // MARK: - Legend

    /// A small "?" in the corner; the legend opens on tap. It shows by itself the first time
    /// someone opens a map, then stays out of the way.
    private var legendButton: some View {
        Button {
            showingLegend.toggle()
        } label: {
            Image(systemName: "questionmark")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.primary)
                .frame(width: DS.Size.s36, height: DS.Size.s36)
                .background {
                    Circle().fill(reduceTransparency
                        ? AnyShapeStyle(Color(UIColor.secondarySystemBackground))
                        : AnyShapeStyle(.regularMaterial))
                }
                .shadow(color: .black.opacity(DS.Opacity.o12), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        // The circle keeps its size, so the "?" stops growing before it spills out of it;
        // a long press shows it large instead
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityShowsLargeContentViewer {
            Label("Map key", systemImage: "questionmark")
        }
        .accessibilityLabel("Map key")
        .popover(isPresented: $showingLegend) {
            // The popover is the card: no second background or padding inside it
            legend
                .padding(DS.Space.l)
                .presentationCompactAdaptation(.popover)
        }
        .onAppear {
            if !hasSeenMapLegend {
                hasSeenMapLegend = true
                showingLegend = true
            }
        }
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            LegendRow(color: .adventureOrange, label: "Stamped")
            LegendRow(color: .secondary, label: "Not yet visited")
            if upNext != nil {
                LegendRow(color: .adventureOrange, label: "Up next (pulsing)", isRing: true)
            }
            if !visibleCustomPlaces.isEmpty {
                LegendRow(color: DS.Palette.wishlist, label: "Your places")
            }
        }
    }

    // MARK: - Actions

    private func stamp(_ building: Building) {
        withAnimation(DS.Motion.Spring.standard) { viewModel.toggleVisited(for: building) }
        if hapticsEnabled { DS.Haptics.play(progress.isVisited(building.id) ? .done : .undo) }
    }

    private func toggleWishlist(_ building: Building) {
        withAnimation(DS.Motion.Spring.standard) { progress.toggleWishlist(building.id) }
        if hapticsEnabled { DS.Haptics.play(.tap) }
    }

    /// Moves the card to the previous/next landmark in walking order.
    /// While touring a trip, it moves to the trip's previous/next stop instead
    /// and the tour carries on from there. A landmark tour carries on the same way,
    /// so a time walk keeps turning the old map to each stop's year.
    private func step(by offset: Int) {
        if let trip = touringTrip, let currentIndex = tripTourStepIndex {
            let steps = tourSteps(for: trip)
            guard currentIndex < steps.count else { return }
            let nextIndex = (currentIndex + offset + steps.count) % steps.count
            startTour(of: trip, from: nextIndex, currentDay: steps[currentIndex].dayNumber)
            return
        }
        let wasTouring = isTouring
        stopTour()
        let stops = route
        guard !stops.isEmpty else { return }
        let currentIndex = stops.firstIndex { $0.id == selectedBuilding?.id } ?? -1
        let nextIndex = (currentIndex + offset + stops.count) % stops.count
        if wasTouring {
            startTour(from: nextIndex)
        } else {
            flyTo(stops[nextIndex])
        }
    }

    private func stopLabel(for building: Building) -> String? {
        // While touring a trip, the card shows the trip's numbering instead
        if let tripTourLabel { return tripTourLabel }
        let stops = route
        guard let index = stops.firstIndex(where: { $0.id == building.id }) else { return nil }
        return "Stop \(index + 1) of \(stops.count)"
    }

    /// "Start a Walking Tour" from Siri or Shortcuts, if it's for this city
    private func startRequestedTour() {
        guard let city = navManager.tourRequestCity, city.name == cityName else { return }
        navManager.tourRequestCity = nil
        stopTour()
        // Give the city a moment to appear first, like a trip's Tour button
        Task {
            try? await Task.sleep(for: .seconds(1))
            startTour()
        }
    }

    #if os(macOS)
    /// Mac: "Open a Landmark" flies to it and opens its page, since the map is the city's main view
    private func openRequestedLandmark() {
        guard let request = navManager.landmarkRequest, request.city.name == cityName,
              let building = buildings.first(where: { $0.id == request.buildingID })
        else { return }
        navManager.landmarkRequest = nil
        flyTo(building)
        detailBuilding = building
    }
    #endif

    /// Flies to each landmark in walking order, pausing on each so its card can be read.
    private func startTour(from startIndex: Int = 0) {
        let stops = route
        guard !stops.isEmpty else { return }
        startCitySound()
        tourTask = Task { @MainActor in
            for building in stops.dropFirst(startIndex) {
                if Task.isCancelled { break }
                flyTo(building, duration: 2.5)
                try? await Task.sleep(for: .seconds(7))
            }
            // A cancelled tour was already cleaned up by stopTour(). Clearing tourTask
            // here too could wipe out a new tour that started in the meantime.
            if !Task.isCancelled {
                selectedBuilding = nil
                withAnimation(cameraAnimation(duration: 3)) { fitCamera() }
                tourTask = nil
                stopCitySound()
                offerToursAfterTimeWalk()
            }
        }
    }

    /// A finished Time Walk is when someone most wants to see the place: once per city, offer tours.
    private func offerToursAfterTimeWalk() {
        #if !os(visionOS)
        guard showsOldMap, let city = CityLocation.City(rawValue: cityName), !city.isCampus,
              TourOffer.claim(city: cityName) else { return }
        tourOfferPlace = TourOfferPlace(name: city.hotelSearchName)
        #endif
    }

    private func tourSteps(for trip: Trip) -> [TripTourStep] {
        TripTour.steps(for: trip, buildings: buildings, customPlaces: progress.customPlaces)
    }

    /// Flies through a trip day by day: first an overview of the day's route with a
    /// "Day N" banner, then each stop in order, pausing so its card can be read.
    /// `startIndex` and `currentDay` let ◀ ▶ restart the tour part-way through;
    /// the day overview only shows again when the new stop is on a different day.
    private func startTour(of trip: Trip, from startIndex: Int = 0, currentDay startDay: Int = 0) {
        let steps = tourSteps(for: trip)
        guard steps.indices.contains(startIndex) else { return }
        stopTour()
        // Show every pin, so no stop on the trip is hidden by a filter
        filter = .all
        styleFilter = nil
        touringTrip = trip
        startCitySound()
        tourTask = Task { @MainActor in
            var currentDay = startDay
            for (index, step) in steps.enumerated().dropFirst(startIndex) {
                if Task.isCancelled { break }
                if step.dayNumber != currentDay {
                    currentDay = step.dayNumber
                    let dayRoute = steps.filter { $0.dayNumber == currentDay }.map(\.coordinate)
                    showDayOverview(dayNumber: currentDay, route: dayRoute)
                    try? await Task.sleep(for: .seconds(3.5))
                    if Task.isCancelled { break }
                    withAnimation(DS.Motion.standard) { tripTourDayBanner = nil }
                }
                tripTourStepIndex = index
                tripTourLabel = "Day \(step.dayNumber) · Stop \(step.stopNumber) of \(step.stopsInDay)"
                switch step.target {
                case .landmark(let building): flyTo(building, duration: 2.5)
                case .place(let place): flyTo(place, duration: 2.5)
                }
                try? await Task.sleep(for: .seconds(7))
            }
            if !Task.isCancelled {
                selectedBuilding = nil
                selectedPlace = nil
                endTripTour()
                withAnimation(cameraAnimation(duration: 3)) { fitCamera() }
                tourTask = nil
                stopCitySound()
            }
        }
    }

    /// Pulls the camera back to show a whole day's route, with its dashed line and banner.
    private func showDayOverview(dayNumber: Int, route dayRoute: [CLLocationCoordinate2D]) {
        tripTourStepIndex = nil
        selectedBuilding = nil
        selectedPlace = nil
        var banner = "Day \(dayNumber)"
        if let date = touringTrip?.date(ofDayAt: dayNumber - 1) {
            banner += " · \(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))"
        }
        withAnimation(DS.Motion.standard) {
            tripTourLine = dayRoute
            tripTourDayBanner = banner
        }

        guard !dayRoute.isEmpty else { return }
        // Let MapKit fit the day's stops to the screen. Picking a camera distance by
        // hand cut the route off on narrow phone screens. The fit is seen from
        // above; each stop's swoop afterwards is tilted 3D again.
        let points = dayRoute.map(MKMapPoint.init)
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        var box = MKMapRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
        // Room around the stops for their names, the day banner and the chips.
        // At least 500 m, so a one-stop day shows its neighbourhood, not one rooftop.
        // (Map points aren't metres; MapKit converts for this latitude.)
        let minimumMargin = 500 * MKMapPointsPerMeterAtLatitude(dayRoute[0].latitude)
        let margin = max(max(box.width, box.height) * 0.35, minimumMargin)
        box = box.insetBy(dx: -margin, dy: -margin)
        withAnimation(cameraAnimation(duration: 2.5)) {
            position = .rect(box)
        }
    }

    private func stopTour() {
        tourTask?.cancel()
        tourTask = nil
        crossingName = nil
        endTripTour()
        stopCitySound()
    }

    /// Clears the trip tour's banner, card numbering and route line.
    private func endTripTour() {
        touringTrip = nil
        tripTourLabel = nil
        tripTourStepIndex = nil
        withAnimation(DS.Motion.standard) {
            tripTourDayBanner = nil
            tripTourLine = []
        }
    }

    // MARK: - Camera

    /// Frames the city's landmarks with a tilted camera so the buildings stand up in 3D.
    private func fitCamera() {
        guard let median = cityCenter else { return }
        // Fit most landmarks (80%, or all of a small city), ignoring the farthest outliers.
        // Centering on the box around them, not the median landmark, keeps a city whose
        // landmarks sit on two sides (Mackinac: the island and the bridge) in view.
        let byDistance = mappableBuildings.sorted { distanceMeters(median, coordinate(of: $0)) < distanceMeters(median, coordinate(of: $1)) }
        let keepCount = byDistance.count <= 6 ? byDistance.count : max(Int((Double(byDistance.count) * 0.8).rounded(.up)), 1)
        let kept = byDistance.prefix(keepCount).map { coordinate(of: $0) }
        let lats = kept.map(\.latitude), lons = kept.map(\.longitude)
        let center = CLLocationCoordinate2D(latitude: (lats.min()! + lats.max()!) / 2,
                                            longitude: (lons.min()! + lons.max()!) / 2)
        let northSouth = distanceMeters(CLLocationCoordinate2D(latitude: lats.min()!, longitude: center.longitude),
                                        CLLocationCoordinate2D(latitude: lats.max()!, longitude: center.longitude))
        let eastWest = distanceMeters(CLLocationCoordinate2D(latitude: center.latitude, longitude: lons.min()!),
                                      CLLocationCoordinate2D(latitude: center.latitude, longitude: lons.max()!))
        // A portrait screen is narrow, so east-west spread needs more distance than north-south
        let distance = min(max(northSouth * 3.2, eastWest * 4.6, 2_500), 50_000)

        // A tilted camera (pitch) is what makes the buildings stand up in 3D.
        // Straight down (pitch 0) would look like a flat satellite photo.
        position = .camera(MapCamera(centerCoordinate: center, distance: distance, heading: 0, pitch: 60))
    }

    /// Cross the Bridge: drops to the near end facing along the deck, glides
    /// steadily to the far end at deck height, then brings the card back.
    private func cross(_ crossing: BridgeCrossing, of building: Building) {
        stopTour()
        selectedBuilding = nil
        withAnimation(DS.Motion.standard) { crossingName = building.name }
        tourTask = Task { @MainActor in
            withAnimation(cameraAnimation(duration: 2.5)) { position = .camera(crossing.overviewCamera) }
            try? await Task.sleep(for: .seconds(reduceMotion ? 1.5 : 3.5))
            guard !Task.isCancelled else { return }
            withAnimation(cameraAnimation(duration: 3)) { position = .camera(crossing.startCamera) }
            try? await Task.sleep(for: .seconds(reduceMotion ? 1.5 : 3.5))
            guard !Task.isCancelled else { return }
            if reduceMotion {
                position = .camera(crossing.endCamera)
                try? await Task.sleep(for: .seconds(1.5))
            } else {
                // Half-second linear steps chain into one steady glide
                let step = 0.5
                let steps = max(Int(crossing.duration / step), 1)
                for i in 1...steps {
                    guard !Task.isCancelled else { return }
                    withAnimation(.linear(duration: step)) {
                        position = .camera(crossing.camera(at: Double(i) / Double(steps)))
                    }
                    try? await Task.sleep(for: .seconds(step))
                }
                try? await Task.sleep(for: .seconds(0.5))
            }
            guard !Task.isCancelled else { return }
            // Made it to the far end: counts toward the Bridges list and the badge
            progress.recordBridgeCrossing(building.id, allBridgeIDs: CrossableBridge.all.map(\.id))
            withAnimation(DS.Motion.standard) { crossingName = nil }
            tourTask = nil
            flyTo(building, duration: 2)
        }
    }

    /// Swoops the camera down to a landmark and shows its card.
    private func flyTo(_ building: Building, duration: Double = 1.5) {
        // Time walk: the old map turns to the year the landmark was built
        if isTouring, showsOldMap, building.hasKnownYear {
            oldMapYear = HistoricMap.clampedYear(building.yearBuilt)
        }
        let target = coordinate(of: building)
        // The card covers the bottom of the screen. Aiming the camera slightly
        // south of the building pushes the building up into the visible area.
        let aimPoint = CLLocationCoordinate2D(latitude: target.latitude - 0.0015, longitude: target.longitude)
        withAnimation(cameraAnimation(duration: duration)) {
            position = .camera(MapCamera(centerCoordinate: aimPoint, distance: 700, heading: 0, pitch: 65))
        }
        selectedPlace = nil
        selectedBuilding = building
    }

    /// Same swoop for a place the user saved themselves.
    private func flyTo(_ place: CustomPlace, duration: Double = 1.5) {
        let aimPoint = CLLocationCoordinate2D(latitude: place.latitude - 0.0015, longitude: place.longitude)
        withAnimation(cameraAnimation(duration: duration)) {
            position = .camera(MapCamera(centerCoordinate: aimPoint, distance: 700, heading: 0, pitch: 65))
        }
        selectedBuilding = nil
        selectedPlace = place
    }

    // MARK: - Geometry helpers

    private func coordinate(of building: Building) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: building.latitude ?? 0, longitude: building.longitude ?? 0)
    }

    /// Straight-line distance in metres. A degree of longitude shrinks away from the equator.
    private func distanceMeters(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let dx = (b.longitude - a.longitude) * 111_000 * cos(a.latitude * .pi / 180)
        let dy = (b.latitude - a.latitude) * 111_000
        return (dx * dx + dy * dy).squareRoot()
    }

    /// Last known location, only if the user already granted location access (never prompts).
    private func currentLocationIfAllowed() -> CLLocation? {
        let manager = CLLocationManager()
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: return manager.location
        default: return nil
        }
    }
}

// MARK: - Filter

enum MapFilter: String, CaseIterable, Identifiable {
    case all, notVisited, stamped, wishlist, thenNow
    var id: Self { self }

    // LocalizedStringKey so Label looks the titles up in Localizable.strings
    var title: LocalizedStringKey {
        switch self {
        case .all:        "All Landmarks"
        case .notVisited: "Not Visited"
        case .stamped:    "Stamped"
        case .wishlist:   "Want to Visit"
        case .thenNow:    "Then & Now Photos"
        }
    }

    var icon: String {
        switch self {
        case .all:        "building.2"
        case .notVisited: "circle.dashed"
        case .stamped:    "checkmark.seal"
        case .wishlist:   "heart"
        case .thenNow:    "photo.on.rectangle"
        }
    }
}

// MARK: - Pin

/// A bike-share dock: how many bikes are free right now. Generic look, no operator branding.
private struct BikeDockPin: View {
    let station: BikeStation

    private var isEmpty: Bool { !station.isRenting || station.bikes == 0 }

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            Image(systemName: "bicycle")
                .font(.caption2.weight(.bold))
            Text(station.isRenting ? "\(station.bikes)" : "–")
                .font(.caption.weight(.bold).monospacedDigit())
        }
        .foregroundStyle(.white)
        .padding(.horizontal, (DS.Space.xs + DS.Space.xs))
        .padding(.vertical, DS.Space.xs)
        .background(Capsule().fill(isEmpty ? Color.gray : Color.green.mix(with: .black, by: 0.15)))
        .overlay(Capsule().stroke(.white, lineWidth: 1.5))
        .dsShadow(.pin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(station.name))
        .accessibilityValue(station.isRenting
            ? Text("\(station.bikes) bikes, \(station.docks) free docks")
            : Text("Not renting right now"))
    }
}

private struct PinView: View {
    let isVisited: Bool
    let isWishlisted: Bool
    let isUpNext: Bool
    let isSelected: Bool

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .callout) private var pinSize: CGFloat = 32
    @ScaledMetric(relativeTo: .caption) private var pinIconSize: CGFloat = 13

    var body: some View {
        ZStack {
            // Expanding ring on the closest unvisited landmark
            if isUpNext {
                Circle()
                    .stroke(Color.adventureOrange, lineWidth: 3)
                    .frame(width: pinSize, height: pinSize)
                    .scaleEffect(pulse ? 1.9 : 1)
                    .opacity(pulse ? 0 : DS.Opacity.o90)
                    .onAppear {
                        guard !reduceMotion else { return }
                        withAnimation(DS.Motion.Once.ripple) { pulse = true }
                    }
            }
            Circle()
                .fill(isVisited ? Color.adventureOrange : Color(UIColor.systemGray3))
                .frame(width: pinSize, height: pinSize)
                .overlay {
                    if isUpNext { Circle().stroke(Color.adventureOrange, lineWidth: 3) }
                }
                .shadow(radius: 3)
            Image(systemName: isVisited ? "checkmark" : "building.columns")
                .font(.system(size: pinIconSize, weight: .bold))
                .foregroundColor(.white)
        }
        .overlay(alignment: .topTrailing) {
            if isWishlisted {
                Image(systemName: "heart.fill")
                    .font(.system(size: pinIconSize * 0.8))
                    .foregroundStyle(.white, DS.Palette.wishlist)
                    .padding(DS.Space.xs)
                    .background(DS.Palette.wishlist, in: Circle())
                    .offset(x: 6, y: -6)
            }
        }
        .scaleEffect(isSelected ? 1.3 : 1)
        .animation(reduceMotion ? nil : DS.Motion.Spring.d30, value: isSelected)
        // One VoiceOver element per pin (not the tick and the heart separately); the label is set where it's used
        .accessibilityElement(children: .ignore)
    }
}

// MARK: - Floating landmark card

private struct MapLandmarkCard: View {
    let building: Building
    let isVisited: Bool
    let isWishlisted: Bool
    /// Street-level imagery for this landmark, if Apple has it.
    let lookAroundScene: MKLookAroundScene?
    let stopLabel: String?
    let reduceTransparency: Bool
    let onStamp: () -> Void
    let onWishlist: () -> Void
    let onLookAround: () -> Void
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onViewDetails: () -> Void
    let onOpenTickets: (URL) -> Void
    let onAddToTrip: () -> Void
    /// Set only for bridges with a known deck: the 3D fly-across
    let onCrossBridge: (() -> Void)?
    let onClose: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The landmark photo beside the name. Bigger on Mac, where the card has no
    /// street-level strip and there's room for it.
    #if os(macOS)
    private static let photoSize: CGFloat = 120
    #else
    private static let photoSize: CGFloat = 84
    #endif

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            HStack(alignment: .top, spacing: DS.Space.m) {
                WikiBuildingPhoto(building: building, height: Self.photoSize)
                    .frame(width: Self.photoSize)
                    .clipShape(RoundedRectangle(cornerRadius: DS.Radius.small))
                    // New identity per building, so the photo reloads instead of
                    // keeping the previous landmark's image when the card switches
                    .id(building.id)

                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text(building.displayName)
                        .font(.headline)
                        // Long names need more lines with very large text
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
                        .dsTextFit(lines: nil, scale: 0.85)
                    Text([building.displayStyle, building.hasKnownYear ? "Built \(String(building.yearBuilt))" : nil]
                            .compactMap { $0 }
                            .joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    if let stopLabel {
                        Text(stopLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Close")
            }

            #if !os(macOS)
            // Small street-level preview (not on Mac, where Look Around opens Apple Maps
            // and a still picture here would add nothing). Tapping it opens Look Around.
            if let lookAroundScene {
                CardLookAroundPreview(scene: lookAroundScene)
                    // Tall enough to show a tall building, not just its front door
                    .frame(height: DS.Size.s160)
                    .clipShape(RoundedRectangle(cornerRadius: DS.Radius.small))
                    // A clear layer on top takes the tap, so it opens Look Around
                    // instead of being swallowed by Apple's view underneath
                    .overlay {
                        Color.clear
                            .contentShape(RoundedRectangle(cornerRadius: DS.Radius.small))
                            .onTapGesture(perform: onLookAround)
                    }
                    // A fresh preview per landmark, so it doesn't keep the previous street
                    .id(building.id)
                    .accessibilityLabel("Look Around preview of \(building.displayName)")
                    .accessibilityAddTraits(.isButton)
            }
            #endif

            // Quick actions: four across, or two by two with very large text
            QuickActionRow {
                QuickAction(title: isVisited ? "Stamped" : "Stamp",
                            systemImage: isVisited ? "checkmark.seal.fill" : "checkmark.seal",
                            isOn: isVisited, action: onStamp)
                QuickAction(title: isWishlisted ? "Saved" : "Want to Go",
                            systemImage: isWishlisted ? "heart.fill" : "heart",
                            isOn: isWishlisted, action: onWishlist)
                QuickAction(title: "Add to Trip", systemImage: "suitcase.rolling",
                            isOn: false, action: onAddToTrip)
                QuickAction(title: LandmarkLookAround.buttonTitle, systemImage: LandmarkLookAround.buttonSymbol,
                            isOn: false, action: onLookAround)
                    #if os(macOS)
                    // Any landmark can open in Maps, street imagery or not
                    .help(LandmarkLookAround.macHelp)
                    #else
                    .disabled(lookAroundScene == nil)
                    #endif
            }

            HStack(spacing: DS.Space.s) {
                Button(action: onPrevious) {
                    Image(systemName: "chevron.left").frame(width: DS.Size.s28, height: DS.Size.s28)
                }
                .buttonStyle(MapCardButtonStyle())
                .accessibilityLabel("Previous landmark")

                Button(action: onViewDetails) {
                    Label("View Details", systemImage: "building.columns")
                        .frame(maxWidth: .infinity)
                        // minHeight, so the label can grow with large text
                        .frame(minHeight: DS.Size.s28)
                }
                .buttonStyle(MapCardButtonStyle(filled: true))
                .accessibilityHint("Opens the full page for \(building.displayName)")

                // Transit directions in Apple Maps
                if GetThere.canRoute(to: building) {
                    Button { GetThere.open(building) } label: {
                        Image(systemName: "tram.fill").frame(width: DS.Size.s28, height: DS.Size.s28)
                    }
                    .buttonStyle(MapCardButtonStyle())
                    .accessibilityLabel("Get There")
                    .accessibilityHint("Opens transit directions to \(building.displayName) in Apple Maps")
                }

                Button(action: onNext) {
                    Image(systemName: "chevron.right").frame(width: DS.Size.s28, height: DS.Size.s28)
                }
                .buttonStyle(MapCardButtonStyle())
                .accessibilityLabel("Next landmark")
            }

            if let onCrossBridge {
                Button(action: onCrossBridge) {
                    Label("Cross the Bridge", systemImage: "car.side.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(MapCardButtonStyle())
                .accessibilityHint("Flies across the bridge on the 3D map")
            }

            // Stadiums, theatres, concert halls: show what's on there
            if let lat = building.latitude, let lon = building.longitude {
                PlaceEventsView(
                    coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                    placeName: building.name,
                    includeNearby: false,
                    onOpenTickets: onOpenTickets
                )
            }
        }
        .tint(.adventureOrange)
        .padding(DS.Space.l)
        .frame(maxWidth: DS.Size.s520)
        .background {
            RoundedRectangle(cornerRadius: DS.Radius.large)
                .fill(reduceTransparency
                    ? AnyShapeStyle(Color(UIColor.secondarySystemBackground))
                    : AnyShapeStyle(.regularMaterial))
                .dsShadow(.floating)
        }
    }
}

private struct QuickAction: View {
    let title: String
    let systemImage: String
    let isOn: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            VStack(spacing: DS.Space.xs) {
                Image(systemName: systemImage)
                    .font(.title3)
                    // Same height for every symbol, so the tiles line up (the suitcase is taller)
                    .frame(height: DS.Size.s24)
                    .contentTransition(.symbolEffect(.replace))
                    // The title says it; VoiceOver shouldn't read the symbol's name too
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption2.weight(.semibold))
                    // The icon carries the orange; the label stays readable on the card surface
                    .foregroundStyle(isOn ? Color.white : Color.primary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                    .dsTextFit(lines: nil, scale: 0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, DS.Space.s)
        }
        .buttonStyle(MapCardButtonStyle(filled: isOn))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The map cards' buttons, drawn the same on iPhone, iPad and Mac. The system's bordered
/// styles look different on each (on Mac a gray bezel over the orange, faded when the window
/// isn't focused), so the cards draw their own: solid orange with white for the main or "on"
/// action, the card surface with an orange icon for the rest.
private struct MapCardButtonStyle: ButtonStyle {
    var filled = false
    var tint: Color = .adventureOrange

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
        configuration.label
            .font(filled ? .body.weight(.semibold) : nil)
            .padding(.horizontal, DS.Space.s)
            .padding(.vertical, DS.Space.s)
            .foregroundStyle(filled ? Color.white : tint)
            // Off: the solid card surface (as DSActionTileStyle), which stays crisp over the map
            .background(shape.fill(filled ? tint : DS.Palette.cardBackground))
            .overlay(shape.stroke(contrast == .increased && !filled ? Color.primary : .clear, lineWidth: 1.5))
            .contentShape(shape)
            .opacity(configuration.isPressed ? 0.75 : (isEnabled ? 1 : 0.4))
    }
}

/// The cards' quick action buttons: one row normally, a two-column grid at
/// accessibility text sizes, where four across would squash every title.
private struct QuickActionRow<Content: View>: View {
    @ViewBuilder let content: () -> Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: DS.Space.s), GridItem(.flexible(), spacing: DS.Space.s)], spacing: DS.Space.s) {
                content()
            }
        } else {
            HStack(spacing: DS.Space.s) { content() }
        }
    }
}

// MARK: - Look Around preview

/// Street-level imagery that looks at the landmark. A request by coordinate gets the nearest
/// panorama facing any direction (often a fence or the next building), so we first look the
/// place up by name nearby: a scene for an Apple Maps place is framed on that place, as in
/// Apple Maps. Falls back to the coordinate when Apple has no matching place.
enum LandmarkLookAround {
    static func scene(named name: String?, at coordinate: CLLocationCoordinate2D) async -> MKLookAroundScene? {
        if let name, !name.isEmpty, let item = await place(named: name, near: coordinate),
           let scene = try? await MKLookAroundSceneRequest(mapItem: item).scene {
            return scene
        }
        return try? await MKLookAroundSceneRequest(coordinate: coordinate).scene
    }

    #if os(macOS)
    /// Opens the place in Apple Maps (Look Around is one click away there)
    static func openInAppleMaps(name: String?, at coordinate: CLLocationCoordinate2D) {
        var components = URLComponents(string: "https://maps.apple.com/")!
        components.queryItems = [URLQueryItem(name: "ll", value: "\(coordinate.latitude),\(coordinate.longitude)")]
        if let name, !name.isEmpty { components.queryItems?.append(URLQueryItem(name: "q", value: name)) }
        if let url = components.url { NSWorkspace.shared.open(url) }
    }
    #endif

    /// The Look Around button: on Mac it leaves the app for Apple Maps, so it says so
    #if os(macOS)
    static let buttonTitle = "Open in Maps"
    static let buttonSymbol = "arrow.up.forward.app"
    static let macHelp = "Opens this place in Apple Maps, where you can look around"
    #else
    static let buttonTitle = "Look Around"
    static let buttonSymbol = "binoculars"
    #endif

    /// The Apple Maps place with this name within about 250 m of the landmark
    private static func place(named name: String, near coordinate: CLLocationCoordinate2D) async -> MKMapItem? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = name
        request.region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 600, longitudinalMeters: 600)
        guard let items = await MapSearch.mapItems(for: request) else { return nil }
        let here = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return items.first { item in
            let c: CLLocationCoordinate2D
            if #available(iOS 26.0, macOS 26.0, visionOS 26.0, *) {
                c = item.location.coordinate
            } else {
                c = item.placemark.coordinate
            }
            return CLLocation(latitude: c.latitude, longitude: c.longitude).distance(from: here) < 250
        }
    }
}

/// The card's small street-level picture. SwiftUI's LookAroundPreview shows
/// full-screen Look Around's close button, compass and street name on iPad,
/// because the iPad is a "regular width" screen. Wrapping Apple's view controller
/// lets us tell it the space is compact (like iPhone) so it stays a plain picture.
private struct CardLookAroundPreview: UIViewControllerRepresentable {
    let scene: MKLookAroundScene

    func makeUIViewController(context: Context) -> MKLookAroundViewController {
        let controller = MKLookAroundViewController(scene: scene)
        controller.badgePosition = .bottomTrailing
        // Taps open the full-screen Look Around instead of moving around in the small preview
        controller.isNavigationEnabled = false
        #if os(iOS)
        controller.traitOverrides.horizontalSizeClass = .compact
        #endif
        return controller
    }

    func updateUIViewController(_ controller: MKLookAroundViewController, context: Context) {
        // Only a different landmark's scene: setting it again on every SwiftUI refresh
        // puts the viewer back where it started, so dragging around never sticks
        if controller.scene !== scene { controller.scene = scene }
    }
}

// MARK: - Custom place pin and card

/// A landmark or a saved place, so both kinds of pin can share a bubble.
private enum CityMapItem: Identifiable {
    case landmark(Building)
    case place(CustomPlace)

    var id: String {
        switch self {
        case .landmark(let building): "landmark-" + building.id
        case .place(let place):       "place-" + place.id
        }
    }

    var coordinate: CLLocationCoordinate2D {
        switch self {
        case .landmark(let building):
            CLLocationCoordinate2D(latitude: building.latitude ?? 0, longitude: building.longitude ?? 0)
        case .place(let place):
            place.coordinate
        }
    }
}

private struct CustomPlacePin: View {
    let category: String?
    let isSelected: Bool
    @ScaledMetric(relativeTo: .callout) private var pinSize: CGFloat = 32
    @ScaledMetric(relativeTo: .caption) private var pinIconSize: CGFloat = 13
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: CustomPlace.icon(forCategory: category))
            .font(.system(size: pinIconSize, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: pinSize, height: pinSize)
            .background(DS.Palette.wishlist, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(radius: 3)
            .scaleEffect(isSelected ? 1.3 : 1)
            .animation(reduceMotion ? nil : DS.Motion.Spring.d30, value: isSelected)
    }
}

private struct CustomPlaceCard: View {
    let place: CustomPlace
    let hasLookAround: Bool
    let reduceTransparency: Bool
    let onLookAround: () -> Void
    let onOpenWebPage: (URL) -> Void
    let onAddToTrip: () -> Void
    let onRemove: () -> Void
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL

    private var mapsURL: URL? {
        let name = place.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "maps://?ll=\(place.latitude),\(place.longitude)&q=\(name)")
    }

    private var phoneURL: URL? {
        guard let phone = place.phoneNumber else { return nil }
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        return digits.isEmpty ? nil : URL(string: "tel:\(digits)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            HStack(alignment: .top, spacing: DS.Space.m) {
                Image(systemName: CustomPlace.icon(forCategory: place.category))
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: DS.Size.s52, height: DS.Size.s52)
                    .background(DS.Palette.wishlist, in: RoundedRectangle(cornerRadius: DS.Radius.small))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text(place.name).font(.headline).lineLimit(2)
                    if let address = place.address {
                        Text(address).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                    }
                    Label("Your place", systemImage: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(DS.Palette.wishlist)
                }
                Spacer(minLength: 0)
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Close")
            }

            QuickActionRow {
                QuickAction(title: LandmarkLookAround.buttonTitle, systemImage: LandmarkLookAround.buttonSymbol,
                            isOn: false, action: onLookAround)
                    #if os(macOS)
                    .help(LandmarkLookAround.macHelp)
                    #else
                    .disabled(!hasLookAround)
                    #endif
                if let website = place.websiteURL {
                    QuickAction(title: "Website", systemImage: "safari", isOn: false) { onOpenWebPage(website) }
                }
                if let phoneURL {
                    QuickAction(title: "Call", systemImage: "phone", isOn: false) { openURL(phoneURL) }
                }
                if let mapsURL {
                    QuickAction(title: "Directions", systemImage: "arrow.triangle.turn.up.right.diamond", isOn: false) {
                        openURL(mapsURL)
                    }
                }
            }

            PlaceEventsView(coordinate: place.coordinate, placeName: place.name,
                            onOpenTickets: onOpenWebPage)

            HStack(spacing: DS.Space.s) {
                Button(action: onAddToTrip) {
                    Label("Add to Trip", systemImage: "suitcase.rolling")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: DS.Size.s28)
                }
                .buttonStyle(MapCardButtonStyle(filled: true))

                Button(role: .destructive, action: onRemove) {
                    Image(systemName: "heart.slash").frame(width: DS.Size.s28, height: DS.Size.s28)
                }
                .buttonStyle(MapCardButtonStyle(tint: .red))
                .accessibilityLabel("Remove from Want to Visit")
            }
        }
        .tint(.adventureOrange)
        .padding(DS.Space.l)
        .frame(maxWidth: DS.Size.s520)
        .background {
            RoundedRectangle(cornerRadius: DS.Radius.large)
                .fill(reduceTransparency
                    ? AnyShapeStyle(Color(UIColor.secondarySystemBackground))
                    : AnyShapeStyle(.regularMaterial))
                .dsShadow(.floating)
        }
    }
}

// MARK: - Legend row

private struct LegendRow: View {
    let color: Color
    let label: LocalizedStringKey
    var isRing = false

    var body: some View {
        HStack(spacing: DS.Space.s) {
            if isRing {
                Circle().stroke(color, lineWidth: 2).frame(width: DS.Size.s10, height: DS.Size.s10)
            } else {
                Circle().fill(color).frame(width: DS.Size.s10, height: DS.Size.s10)
            }
            Text(label)
                .font(.footnote)
                .foregroundStyle(.primary)
        }
    }
}
