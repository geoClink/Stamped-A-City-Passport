//
//  File.swift
//  Stamped!
//
//  Created by George Clinkscales on 1/27/26.
//

import SwiftUI
import PhotosUI
import MapKit
import CoreLocation
import CloudKit
 
struct BuildingDetailView: View {
    // MARK: - Properties
    let building: Building
    /// Not observed: the page only needs `city` (fixed) and `toggleVisited`. Observing it redrew
    /// the whole page on every exchange-rate update the city page made while this one opened.
    /// Stamping still refreshes the page through `progressManager`.
    let viewModel: CityDetailViewModel
    // Watched so the wishlist heart updates when tapped
    @ObservedObject private var progressManager = GlobalProgressManager.shared

    // MARK: - Environment & Settings
    @Environment(\.horizontalSizeClass) var sizeClass
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorSchemeContrast) var contrast
    @Environment(\.dynamicTypeSize) var dynamicType
    
    @AppStorage("high_contrast_mode") var appHighContrast = false
    @AppStorage("haptics_enabled") var hapticsEnabled = true
    @AppStorage("use_metric_units") var useMetric = true

    @Environment(\.accessibilityReduceTransparency) var reduceTransparency
    // Reduce Motion: state changes happen without the spring
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    
    // MARK: - State
    @State private var showingAsk = false
    /// The story shows four lines until Read more
    @State private var storyExpanded = false
    @State private var showingPast = false
    @State private var showCamera = false
    @State private var showingDeleteConfirmation = false
    @State private var isEditingPhoto = false
    @State private var showGeocodeError = false
    @State private var geocodeErrorMessage: String = ""
    @State private var showingReportMenu = false
    @State private var noteText: String = ""
    /// Nearby restaurants, nearest first; `meters` is the straight-line distance from this building.
    @State private var nearbyVenues: [(name: String, category: String, meters: CLLocationDistance, mapItem: MKMapItem)] = []
    /// The nearby restaurant whose Apple place card is open.
    @State private var tappedPlace: TappedApplePlace?
    /// True until the restaurant search has run: the section starts as its loading row, and
    /// that row's task runs the search once it scrolls near (see `localFlavorsSection`)
    @State private var isLoadingVenues = true
    @State private var lookAroundScene: MKLookAroundScene? = nil
    @State private var showingLookAround = false
    @State private var showingModelViewer = false
    @State private var existingScanRecord: CKRecord? = nil
    @State private var localModelURL: URL? = nil
    @State private var isCheckingScan = false
    #if os(iOS)
    @State private var showingScan = false
    @State private var showingScanNudge = false
    #endif
 
    // Manipulation State (Zoom/Pan)
    @State private var photoScale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var photoOffset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    // Food cards and their icon grow with the text size so names don't clip
    @ScaledMetric(relativeTo: .subheadline) var flavorCardWidth: CGFloat = 160
    @ScaledMetric(relativeTo: .subheadline) var flavorIconSize: CGFloat = 40
    /// Street photo (or type icon) at the top of each nearby-restaurant card
    @ScaledMetric(relativeTo: .body) private var placeThumbnailHeight: CGFloat = 72
    @ScaledMetric(relativeTo: .largeTitle) var placeholderIconSize: CGFloat = 60
    
    // MARK: - Computed States
    var isVisited: Bool { GlobalProgressManager.shared.isVisited(building.id) }
    var isHighContrast: Bool { contrast == .increased || appHighContrast }
    var shouldStack: Bool { dynamicType >= .accessibility1 }
    
    var formattedHeight: String {
        if useMetric {
            return "\(Int(building.height)) m"
        } else {
            let feet = Double(building.height) * 3.28084
            return "\(Int(feet)) ft"
        }
    }
    
    // MARK: - Main Body
    var body: some View {
        #if DEBUG
        let _ = LandmarkOpenTiming.bodyStarted(building.id)
        #endif
        Group {
            if sizeClass == .regular {
                iPadLayout
            } else {
                iPhoneScrollView
            }
        }
        .background(DS.Palette.pageBackground)
        .toolbarBackground(.hidden, for: .navigationBar)
        #if os(iOS)
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(buildingID: building.id)
        }
        #elseif os(macOS)
        // A Mac has no camera picker: the same button imports an image file instead.
        .fileImporter(isPresented: $showCamera, allowedContentTypes: [.image]) { result in
            guard let url = try? result.get() else { return }
            let didAccess = url.startAccessingSecurityScopedResource()
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
            if let img = UIImage(contentsOf: url) {
                GlobalProgressManager.shared.saveImage(img, for: building.id)
                resetManipulation()
                isEditingPhoto = true
            }
        }
        #endif
        .alert(L.Building.deletePhotoTitle, isPresented: $showingDeleteConfirmation) {
            Button(L.Building.deletePhotoConfirm, role: .destructive) {
                GlobalProgressManager.shared.deleteImage(for: building.id)
                resetManipulation()
                isEditingPhoto = false
            }
            Button(L.CityDetail.cancel, role: .cancel) { }
        } message: {
            Text(L.Building.deletePhotoMessage)
        }
        #if os(macOS)
        // Mac: Look Around inside an app shows a still picture (it can't be moved), so the
        // button opens the landmark in Apple Maps, where Look Around works
        .onChange(of: showingLookAround) { _, show in
            guard show, let lat = building.latitude, let lon = building.longitude else { return }
            showingLookAround = false
            LandmarkLookAround.openInAppleMaps(name: building.name,
                                               at: CLLocationCoordinate2D(latitude: lat, longitude: lon))
        }
        #else
        .fullScreenCover(isPresented: $showingLookAround) {
            if let scene = lookAroundScene {
                LookAroundSheet(scene: scene, buildingName: building.name)
            }
        }
        #endif
        #if os(iOS)
        .sheet(isPresented: $showingScan) {
            ScanBuildingView(building: building, cityName: viewModel.city.name)
        }
        .sheet(isPresented: $showingScanNudge) {
            ScanNudgeSheet(building: building, cityName: viewModel.city.name) {
                showingScanNudge = false
                showingScan = true
            }
        }
        #endif
        .sheet(item: $tappedPlace) { place in
            ApplePlaceSheet(mapItem: place.mapItem, cityName: viewModel.city.name)
        }
        .sheet(isPresented: $showingModelViewer) {
            if let url = localModelURL {
                // A 3D model you turn with a drag: a big sheet on iPad gives it room
                BuildingModelViewer(modelURL: url, buildingName: building.name)
                    .dsLargeSheet()
            }
        }
        #if DEBUG
        .onAppear { LandmarkOpenTiming.appeared(building.id) }
        #endif
        // The story stops when you leave the landmark, so it never keeps talking on another page
        .onDisappear { AudioStoryPlayer.shared.stop() }
        .fullScreenCover(isPresented: $showingPast) {
            StepIntoPastView(building: building, cityName: viewModel.city.name)
        }
        .sheet(isPresented: $showingAsk) {
            if #available(iOS 26.0, macOS 26.0, *) {
                AskBuildingView(building: building, cityName: viewModel.city.name)
            }
        }
        .task(id: building.id) {
            // Only what the first screen needs: the Look Around button. Restaurants load
            // when their section scrolls near.
            await fetchLookAroundScene()
            // The 3D section is hidden while scans are switched off: no CloudKit query then
            if BuildingScanService.isEnabled { await checkForExistingScan() }
        }
    }

    private func checkForExistingScan() async {
        isCheckingScan = true
        existingScanRecord = await BuildingScanService.shared.fetchLatestScan(buildingID: building.id)
        isCheckingScan = false
    }

    private func fetchLookAroundScene() async {
        guard let lat = building.latitude, let lon = building.longitude else { return }
        lookAroundScene = await LandmarkLookAround.scene(
            named: building.name, at: CLLocationCoordinate2D(latitude: lat, longitude: lon))
    }

    private func fetchNearbyVenues() async {
        guard let lat = building.latitude, let lon = building.longitude else {
            isLoadingVenues = false
            return
        }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "restaurant"
        request.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
            latitudinalMeters: 800,
            longitudinalMeters: 800
        )
        request.resultTypes = .pointOfInterest
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [
            .restaurant, .cafe, .bakery, .brewery, .winery, .foodMarket, .nightlife
        ])
        if let items = await MapSearch.mapItems(for: request) {
            let origin = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            nearbyVenues = items.prefix(6).compactMap { item in
                guard let name = item.name else { return nil }
                return (name: name,
                        category: DiningPlaceLabel.category(for: item),
                        meters: DiningPlaceLabel.distance(from: origin, to: item),
                        mapItem: item)
            }
            .sorted { $0.meters < $1.meters }
        }
        // Scrolled away mid-search: keep the loading row, so the search runs again when it's back
        guard !Task.isCancelled else { return }
        isLoadingVenues = false
    }
    
    private func resetManipulation() {
        photoScale = 1.0
        lastScale = 1.0
        photoOffset = .zero
        lastOffset = .zero
    }
}
 
// MARK: - UI Components Extension
extension BuildingDetailView {
    
    private var brandColor: Color { DS.Palette.accent }
    /// Keeps the iPad portrait column at a readable line length
    private var readableWidth: CGFloat { DS.Size.readingMax }
    
    // MARK: - Hero Header
    func heroHeader(height: CGFloat) -> some View {
        let userImage = GlobalProgressManager.shared.userImages[building.id]

        return ZStack(alignment: .bottomTrailing) {
            // The size comes from this clear frame; the photo is laid over it, so a wide
            // photo can't push the page wider than the screen (same as the city hero)
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .overlay {
                    if let uiImage = userImage {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .scaleEffect(photoScale)
                            .offset(photoOffset)
                            .accessibilityLabel(Text("Your photo of \(building.displayName)"))
                    } else {
                        // WikiBuildingPhoto tries Wikipedia first, falls back to asset catalog
                        WikiBuildingPhoto(building: building, height: height)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: DS.Radius.large, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.large, style: .continuous)
                        .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
                )
                .contentShape(Rectangle())
                .gesture(userImage != nil && isEditingPhoto ?
                    AnyGesture(
                        SimultaneousGesture(
                            MagnificationGesture()
                                .onChanged { photoScale = lastScale * $0 }
                                .onEnded { _ in lastScale = photoScale },
                            DragGesture()
                                .onChanged { photoOffset = CGSize(width: lastOffset.width + $0.translation.width, height: lastOffset.height + $0.translation.height) }
                                .onEnded { _ in lastOffset = photoOffset }
                        )
                    ) : nil
                )
            
            // Floating over the photo, so this one keeps its shadow
            photoControls
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .padding(DS.Space.m)
                .shadow(color: .black.opacity(isHighContrast ? 0 : DS.Opacity.o20), radius: 10, x: 0, y: 5)
        }
    }
 
    // MARK: - iPad Layout
    private var iPadLayout: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            
            if isLandscape {
                HStack(alignment: .top, spacing: DS.Space.section) {
                    heroHeader(height: max(0, geo.size.height - DS.Space.l * 2))
                        .frame(width: geo.size.width * 0.50)
                        .padding(.vertical, DS.Space.l)
                    
                    ScrollView(showsIndicators: false) {
                        detailContent
                            .padding(.vertical, DS.Space.l)
                            .padding(.bottom, DS.Space.section)
                    }
                }
                .dsPageMargin()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: DS.Space.xl) {
                        heroHeader(height: 400)
                        detailContent
                    }
                    .frame(maxWidth: readableWidth)
                    .dsPageMargin()
                    .padding(.top, DS.Space.l)
                    .padding(.bottom, DS.Space.section)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
    
    private var placeholderHero: some View {
        VStack(spacing: DS.Space.m) {
            Image(systemName: "camera.badge.ellipsis")
                .font(.system(size: placeholderIconSize))
                .foregroundStyle(isHighContrast ? Color.primary.gradient : brandColor.gradient)
            
            Text(L.Building.capturePhoto)
                .font(.caption.weight(.semibold))
                .foregroundColor(isHighContrast ? .primary : .secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isHighContrast ? Color.clear : brandColor.opacity(DS.Opacity.o12))
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.large, style: .continuous))
    }
 
    private var photoControls: some View {
        let userImage = GlobalProgressManager.shared.userImages[building.id]
        
        // Small icon buttons floating on the photo: capped at the largest standard text size, since
        // at accessibility sizes the icons outgrew their 44 pt buttons and overlapped. Each has a label.
        return HStack(spacing: DS.Space.none) {
            if userImage != nil {
                Button {
                    withAnimation(reduceMotion ? nil : DS.Motion.Spring.standard) {
                        isEditingPhoto.toggle()
                    }
                    if hapticsEnabled { DS.Haptics.play(.tap) }
                } label: {
                    Image(systemName: isEditingPhoto ? "lock.open.fill" : "lock.fill")
                        .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                        .foregroundColor(isEditingPhoto ? brandColor : .primary)
                }
                .accessibilityLabel(isEditingPhoto ? Text("Lock photo") : Text("Unlock photo for editing"))
                Divider().frame(height: DS.Size.s20)
            }

            PhotosPicker(selection: Binding(get: { nil }, set: { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run {
                            GlobalProgressManager.shared.saveImage(img, for: building.id)
                            resetManipulation()
                            isEditingPhoto = true
                        }
                    }
                }
            }), matching: .images) {
                Image(systemName: "photo.fill").frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
            }
            .accessibilityLabel("Choose photo from library")

            Divider().frame(height: DS.Size.s20)

            #if os(iOS)
            Button { showCamera = true } label: {
                Image(systemName: "camera.fill").frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
            }
            .accessibilityLabel("Take photo with camera")
            #elseif os(macOS)
            Button { showCamera = true } label: {
                Image(systemName: "folder.fill").frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
            }
            .accessibilityLabel("Choose image file")
            #endif

            if isEditingPhoto {
                if photoScale != 1.0 || photoOffset != .zero {
                    Divider().frame(height: DS.Size.s20)
                    Button {
                        withAnimation(reduceMotion ? nil : DS.Motion.Spring.standard) {
                            resetManipulation()
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                            .foregroundColor(brandColor)
                    }
                    .accessibilityLabel("Reset photo position")
                }

                if userImage != nil {
                    Divider().frame(height: DS.Size.s20)
                    Button { showingDeleteConfirmation = true } label: {
                        Image(systemName: "trash.fill")
                            .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                            .foregroundColor(.red)
                    }
                    .accessibilityLabel("Delete photo")
                }
            }
        }
        .foregroundColor(.primary)
        .background(reduceTransparency ? AnyShapeStyle(Color(UIColor.systemBackground)) : AnyShapeStyle(.ultraThinMaterial))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(isEditingPhoto ? brandColor : Color.primary, lineWidth: isHighContrast ? 2 : (isEditingPhoto ? 1 : 0))
        )
    }
 
    // MARK: - iPhone Layout
    private var iPhoneScrollView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.xl) {
                heroHeader(height: 340)
                detailContent
            }
            .dsPageMargin()
            .padding(.top, DS.Space.s)
            .padding(.bottom, DS.Space.section)
            .containerRelativeFrame([.horizontal])
        }
    }
    
    /// Everything under the photo, shared by iPhone and iPad: name and facts, the
    /// stamp button, then the reading sections.
    private var detailContent: some View {
        // Lazy: the sections below the first screen (gallery, old photos, timeline, food,
        // hotels) are built, and start their downloads, only as they scroll near. A plain
        // VStack built them all on open and started a dozen network loads at once.
        LazyVStack(alignment: .leading, spacing: DS.Space.section) {
            // Name, facts and the stamp first, then the story (four lines, the rest behind
            // Read more) so it sits on the first screen. Tours, the address and the note follow.
            VStack(alignment: .leading, spacing: DS.Space.l) {
                titleHeader
                factChips
                actionButtons
            }
            aboutSection
            VStack(alignment: .leading, spacing: DS.Space.l) {
                toursButton
                addressCard
            }
            if isVisited {
                BuildingNoteField(buildingID: building.id, noteText: $noteText, isHighContrast: isHighContrast)
            }
            // Step-free access from OpenStreetMap; hidden when OSM doesn't say
            LandmarkAccessibilitySection(building: building, isHighContrast: isHighContrast)
            BuildingPhotoGallery(building: building, isHighContrast: isHighContrast)
            // Hidden when no archive has anything for it
            HistoricPhotosSection(building: building, cityName: viewModel.city.name,
                                  inUnitedStates: viewModel.city.country == .unitedStates,
                                  isHighContrast: isHighContrast)
            HistoryTimelineSection(building: building, cityName: viewModel.city.name, isHighContrast: isHighContrast)
            if BuildingScanService.isEnabled {
                threeDModelSection
            }
            localFlavorsSection
            // Restaurant search on OpenTable near this building; hidden until the camref is set
            OpenTableButton(latitude: building.latitude, longitude: building.longitude) { AnyView(linkStyle($0)) }
                .buttonStyle(.plain)
            // Food tours on GetYourGuide (cities only), styled like Tours & Tickets
            FoodToursButton(city: viewModel.city) { AnyView(linkStyle($0)) }
                .buttonStyle(.plain)
            StaysNearbySection(building: building, cityName: viewModel.city.name,
                               rentalSearchName: viewModel.city.hotelSearchName, isHighContrast: isHighContrast)
            reportIssueButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
 
    // MARK: - Global Components
    var titleHeader: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Text(building.displayName)
                .font(.system(sizeClass == .regular ? .largeTitle : .title, design: .serif))
                .fontWeight(.bold)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            // "Designed by …", tappable through to the architect's page
            ArchitectLink(building: building, isHighContrast: isHighContrast)
            if isVisited, let date = GlobalProgressManager.shared.visitDates[building.id] {
                Label("Stamped \(date.formatted(date: .abbreviated, time: .omitted))", systemImage: "checkmark.seal.fill")
                    .font(.caption.bold())
                    .foregroundColor(isHighContrast ? .primary : brandColor)
            }
        }
        .onAppear {
            noteText = GlobalProgressManager.shared.buildingNotes[building.id] ?? ""
        }
    }

    /// Year, style, height and stories as a wrapping row of chips. Each is left out when
    /// the registry doesn't know it.
    @ViewBuilder
    var factChips: some View {
        let tint: Color = isHighContrast ? .primary : .secondary
        let hasFacts = building.hasKnownYear || building.knownStyle != nil || building.height > 0 || building.numberOfStories > 0
        if hasFacts {
            ChipFlowLayout(spacing: DS.Space.s) {
                if building.hasKnownYear {
                    DSChip(text: "\(L.Building.built) \(building.yearBuilt)", systemImage: "calendar", tint: tint)
                }
                if let style = building.displayStyle {
                    DSChip(text: style, systemImage: "building.columns", tint: tint)
                }
                if building.height > 0 {
                    DSChip(text: "\(L.Building.height) \(formattedHeight)", systemImage: "arrow.up.and.down", tint: tint)
                }
                if building.numberOfStories > 0 {
                    DSChip(text: "\(L.Building.stories) \(building.numberOfStories)", systemImage: "building.2", tint: tint)
                }
            }
        }
    }

    /// The Stamp button on its own line, then one row of compact tiles: Want to Visit,
    /// Look Around and Get There (stacked at accessibility text sizes).
    var actionButtons: some View {
        let layout = shouldStack
            ? AnyLayout(VStackLayout(spacing: DS.Space.m))
            : AnyLayout(HStackLayout(alignment: .top, spacing: DS.Space.m))

        return VStack(spacing: DS.Space.m) {
            bottomActionButton
            layout {
                wishlistButton
                #if os(macOS)
                // Mac: Open in Maps, for any landmark on the map
                if building.latitude != nil && building.longitude != nil {
                    lookAroundButton
                }
                #else
                if lookAroundScene != nil {
                    lookAroundButton
                }
                #endif
                if GetThere.canRoute(to: building) {
                    getThereButton
                }
            }
        }
    }

    // MARK: - Get There button
    /// Transit directions in Apple Maps from wherever the user is.
    var getThereButton: some View {
        Button {
            DS.Haptics.play(.tap)
            GetThere.open(building)
        } label: {
            Label("Get There", systemImage: "tram.fill")
        }
        .buttonStyle(DSActionTileStyle(tint: brandColor, isHighContrast: isHighContrast))
        .accessibilityHint("Opens transit directions to \(building.displayName) in Apple Maps")
    }
 
    /// Long enough that four lines would cut it (about 45 characters a line on iPhone)
    private var storyIsLong: Bool { building.displayDescription.count > 200 }

    var aboutSection: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("building.historicalSignificance", systemImage: "book.closed", isHighContrast: isHighContrast)
            // Listen, Ask and Step into the Past as one wrapping row of pills
            ChipFlowLayout(spacing: DS.Space.s) {
            // Hear the story read aloud, e.g. while standing in front of the building
            ListenButton(building: building, tint: brandColor)
            // Ask it a question; it answers from Stamped's facts, on the device
            if AskBuilding.canOffer {
                Button {
                    showingAsk = true
                } label: {
                    Label("Ask", systemImage: "bubble.left.and.text.bubble.right")
                }
                .buttonStyle(DSPillButtonStyle(tint: brandColor, isHighContrast: isHighContrast))
                .accessibilityHint(Text("Ask this landmark a question"))
            }
            // An old film of the city, or its old photos with the story read aloud
            Button {
                showingPast = true
            } label: {
                Label("Step into the Past", systemImage: "film")
            }
            .buttonStyle(DSPillButtonStyle(tint: brandColor, isHighContrast: isHighContrast))
            }
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(building.displayDescription)
                    .font(.body)
                    .lineSpacing(DS.Space.xs)
                    .lineLimit(storyExpanded || !storyIsLong ? nil : 4)
                    .fixedSize(horizontal: false, vertical: true)
                if storyIsLong {
                    Button {
                        withAnimation(DS.Motion.quick) { storyExpanded.toggle() }
                    } label: {
                        Text(storyExpanded ? "Show less" : "Read more")
                            .frame(minHeight: DS.Size.tapTarget, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isHighContrast ? Color.primary : brandColor)
                    .buttonStyle(.plain)
                }
            }
            WikiDescriptionCard(building: building, isHighContrast: isHighContrast)
        }
    }

    /// The address (taps through to Maps), with the actions rather than in its own section;
    /// the other specs are the chips under the name.
    var addressCard: some View {
        specCard(label: L.Building.location, value: building.address, icon: "mappin.and.ellipse")
    }

    /// Guided tours and tickets on GetYourGuide, with the other actions. Cities only: campus
    /// buildings rarely have tours of their own, and a search for one lands on unrelated tours.
    @ViewBuilder
    var toursButton: some View {
        if !viewModel.city.isCampus {
            ToursButton(landmark: building.name, place: viewModel.city.hotelSearchName) { label in
                AnyView(linkStyle(label))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    var localFlavorsSection: some View {
        // Only show the section if the building has coordinates (so we can search)
        // or if there are legacy hardcoded spots to fall back on.
        if isLoadingVenues {
            DSLoadingRow(text: "Finding nearby spots…", layout: .rail(3))
                .task(id: building.id) { await fetchNearbyVenues() }
        } else if !nearbyVenues.isEmpty {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                DSSectionHeader("building.localFlavors", systemImage: "fork.knife", isHighContrast: isHighContrast)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: DS.Space.m) {
                        ForEach(nearbyVenues, id: \.name) { venue in
                            localFlavorCard(name: venue.name, category: venue.category, meters: venue.meters, mapItem: venue.mapItem) {
                                tappedPlace = TappedApplePlace(mapItem: venue.mapItem)
                            }
                        }
                    }
                    .padding(.horizontal, DS.Space.xxs)
                }
                Text("Dining data from Apple Maps. Stamped is not responsible for venue quality.")
                    .font(.caption2).foregroundColor(isHighContrast ? .primary : .secondary)
            }
        } else if building.latitude == nil, !building.foodSpots.isEmpty {
            // No coordinates — fall back to hardcoded spots
            foodSpotsSection(spots: building.foodSpots)
        }
    }

    /// The round fork-and-knife badge at the top of each food card.
    private var flavorIcon: some View {
        ZStack {
            Circle()
                .fill(isHighContrast ? Color.primary.opacity(DS.Opacity.o10) : brandColor.opacity(DS.Opacity.o15))
                .frame(width: flavorIconSize, height: flavorIconSize)
            Image(systemName: "fork.knife")
                .font(.subheadline.bold())
                .foregroundColor(isHighContrast ? .primary : brandColor)
        }
    }

    /// Food cards: the grouped card surface, a fixed width that grows with the text size.
    private func flavorCardStyle<Content: View>(_ content: Content) -> some View {
        content.dsRailCard(width: flavorCardWidth, isHighContrast: isHighContrast)
    }

    /// A nearby restaurant card; a tap opens Apple's place card (photos, hours, ratings) in the app.
    private func localFlavorCard(name: String, category: String, meters: CLLocationDistance, mapItem: MKMapItem, onTap: @escaping () -> Void) -> some View {
        // "4 min walk" or "1.2 km", formatted here so it follows the units setting live.
        let distance = DiningPlaceLabel.distanceText(meters: meters, useMetric: useMetric)
        let card = flavorCardStyle(VStack(alignment: .leading, spacing: DS.Space.s) {
            // Apple's street photo of the place, or an icon for its type (café, bakery, bar…)
            PlaceThumbnail(mapItem: mapItem, category: mapItem.pointOfInterestCategory,
                           height: placeThumbnailHeight, isHighContrast: isHighContrast)

            Text(name)
                .font(.subheadline).fontWeight(.bold)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundColor(.primary)

            Spacer(minLength: DS.Space.xs)

            HStack(alignment: .bottom, spacing: DS.Space.xs) {
                // Category above distance, each on its own line, so the narrow card never
                // wraps mid-label (a joined "4 min walk · CAFÉ" broke at the dot)
                VStack(alignment: .leading, spacing: DS.Space.xxs) {
                    Text(category.localizedUppercase)
                        .font(.caption2.weight(.semibold))
                    Text(distance)
                        .font(.caption2)
                }
                .foregroundColor(isHighContrast ? .primary : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(isHighContrast ? .primary : .secondary)
            }
        })

        return Button {
            DS.Haptics.play(.tap)
            onTap()
        } label: {
            card
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), \(category), \(distance)")
        .accessibilityHint("Shows photos, hours and ratings")
    }

    func foodSpotsSection(spots: [String]) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("building.localFlavors", systemImage: "fork.knife", isHighContrast: isHighContrast)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: DS.Space.m) {
                    ForEach(spots, id: \.self) { spot in
                        foodSpotCard(spot: spot)
                    }
                }
                .padding(.horizontal, DS.Space.xxs)
            }
        }
    }
 
    private func foodSpotCard(spot: String) -> some View {
        flavorCardStyle(VStack(alignment: .leading, spacing: DS.Space.s) {
            flavorIcon
            
            Text(spot)
                .font(.subheadline)
                .fontWeight(.bold)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true) // Prevents truncation
                .multilineTextAlignment(.leading)
                .foregroundColor(.primary)
            
            Spacer(minLength: DS.Space.xs)
            
            Text(L.Building.nearby)
                .font(.caption2.weight(.semibold))
                .fontWeight(.semibold)
                .foregroundColor(isHighContrast ? .primary : .secondary)
                .textCase(.uppercase)
        })
    }

    /// Outbound links (tours, OpenTable, food tours) in the app's one link-card look.
    private func linkStyle<Content: View>(_ content: Content) -> some View {
        content.labelStyle(DSLinkLabelStyle(isHighContrast: isHighContrast))
    }

    /// Saves the landmark to the user's "Want to Visit" list for a future trip.
    var wishlistButton: some View {
        let isSaved = progressManager.isWishlisted(building.id)
        return Button {
            withAnimation(reduceMotion ? nil : DS.Motion.Spring.standard) { progressManager.toggleWishlist(building.id) }
            if hapticsEnabled { DS.Haptics.play(.tap) }
        } label: {
            Label {
                Text(isSaved ? LocalizedStringKey("Saved") : LocalizedStringKey("Want to Visit"))
            } icon: {
                Image(systemName: isSaved ? "heart.fill" : "heart")
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .buttonStyle(DSActionTileStyle(tint: DS.Palette.wishlist, isHighContrast: isHighContrast))
        .accessibilityLabel(isSaved ? Text("Remove from Want to Visit") : Text("Add to Want to Visit"))
    }

    /// The page's one primary action: filled orange until stamped, then a green "Visited" state.
    var bottomActionButton: some View {
        let fill: Color = isVisited ? Color.green.opacity(DS.Opacity.o15) : brandColor
        let textColor: Color = isVisited ? .green : .white
        
        return Button(action: handleActionTap) {
            Label(isVisited ? L.Building.visited : L.Building.markVisited, systemImage: isVisited ? "checkmark.seal.fill" : "checkmark.seal")
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.vertical, DS.Space.l)
                .padding(.horizontal, DS.Space.m)
                .frame(maxWidth: .infinity)
                .foregroundColor(isHighContrast ? .primary : textColor)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                        .fill(isHighContrast ? Color.clear : fill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                        .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
                )
        }
        .buttonStyle(.plain)
        .accessibilityHint(isVisited ? Text("Tap to remove stamp from this building") : Text("Marks this building as visited and stamps your passport"))
    }
 
    func specCard(label: String, value: String, icon: String) -> some View {
        HStack(spacing: DS.Space.l) {
            Image(systemName: icon)
                .foregroundColor(isHighContrast ? .primary : brandColor)
                .font(.body.weight(isHighContrast ? .bold : .regular))
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(label)
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .foregroundColor(isHighContrast ? .primary : .secondary)
                if label == L.Building.location {
                    Button(action: {
                        Task { await openInMaps(address: value) }
                    }) {
                        Text(value)
                            .font(.callout)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Opens in Maps"))
                    .alert(L.Building.mapErrorTitle, isPresented: $showGeocodeError, actions: {
                        Button(L.Building.mapOK, role: .cancel) { showGeocodeError = false }
                    }, message: {
                        Text(geocodeErrorMessage)
                    })
                } else {
                    Text(value)
                        .font(.callout)
                        .fontWeight(.semibold)
                }
            }
            Spacer(minLength: 0)
            if label == L.Building.location {
                Image(systemName: "arrow.up.right.square")
                    .font(.body)
                    .foregroundColor(isHighContrast ? .primary : .secondary)
                    .accessibilityHidden(true)
            }
        }
        .dsCard(isHighContrast: isHighContrast)
    }
 
    // Open the provided address in Apple Maps. Prefer coordinate-based pin if geocoding succeeds.
    private func openInMaps(address: String) async {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
 
        // Try to geocode via our GeocodingManager
        // debug log start
        print("openInMaps: attempting geocode for: \(trimmed)")
        // If building already has coordinates, use them immediately
        if let lat = building.latitude, let lon = building.longitude {
            print("openInMaps: using building coordinates \(lat),\(lon)")
            let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))
            let mapItem = MKMapItem(placemark: placemark)
            mapItem.name = building.name
            let launchOptions: [String: Any] = [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving]
             await MainActor.run {
                 _ = mapItem.openInMaps(launchOptions: launchOptions)
             }
             return
         }
 
         if let coord = await GeocodingManager.shared.coordinate(for: trimmed) {
              print("openInMaps: geocoded to \(coord.latitude),\(coord.longitude)")
              let placemark = MKPlacemark(coordinate: coord)
              let mapItem = MKMapItem(placemark: placemark)
              mapItem.name = building.name
              let launchOptions: [String: Any] = [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving]
              await MainActor.run {
                  // openInMaps returns a Bool; explicitly ignore it to avoid unused-result warnings
                  _ = mapItem.openInMaps(launchOptions: launchOptions)
              }
              return
          } else {
             // geocoding failed — fallback to search URL and show an alert to the user explaining it
             let urlStr = "http://maps.apple.com/?q=\(trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
             print("openInMaps: geocode failed, falling back to URL search: \(urlStr)")
             await MainActor.run {
                 if let url = URL(string: urlStr) {
                     UIApplication.shared.open(url)
                 }
                 geocodeErrorMessage = L.Building.mapErrorMessage
                 showGeocodeError = true
             }
         }
     }
    
    func handleActionTap() {
        let wasUnvisited = !isVisited
        withAnimation(reduceMotion ? nil : DS.Motion.Spring.standard) { viewModel.toggleVisited(for: building) }
        if hapticsEnabled { DS.Haptics.play(isVisited ? .done : .undo) }
        if noteText.isEmpty {
            noteText = GlobalProgressManager.shared.buildingNotes[building.id] ?? ""
        }
        #if os(iOS)
        // Show scan nudge after the stamp animation plays, but only when:
        // - user just stamped (wasn't visited before)
        // - no community scan exists yet
        if BuildingScanService.isEnabled && wasUnvisited && existingScanRecord == nil && !isCheckingScan {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                showingScanNudge = true
            }
        }
        #endif
    }

    // MARK: - 3D Model Section

    /// One tappable row in the 3D Model card: icon, title, subtitle and a chevron.
    private func modelRow(icon: String, title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        HStack(spacing: DS.Space.m) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(isHighContrast ? Color.primary : brandColor)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(title)
                    .font(.subheadline).fontWeight(.semibold).foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption2).foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption).foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
                .accessibilityHidden(true)
        }
        .dsCard(isHighContrast: isHighContrast)
        .contentShape(Rectangle())
    }

    var threeDModelSection: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("3D Model", systemImage: "rotate.3d", isHighContrast: isHighContrast)

            if isCheckingScan {
                DSLoadingRow(text: "Checking for 3D model…", layout: .rows(1))

            } else if let record = existingScanRecord {
                // A scan exists — show View button
                Button {
                    DS.Haptics.play(.tap)
                    Task {
                        localModelURL = try? await BuildingScanService.shared.localModelURL(for: record)
                        if localModelURL != nil { showingModelViewer = true }
                    }
                } label: {
                    modelRow(icon: "rotate.3d", title: "View in 3D", subtitle: "Community scan available")
                }
                .buttonStyle(.plain)

                #if os(iOS)
                Button {
                    DS.Haptics.play(.tap)
                    showingScan = true
                } label: {
                    Label("Contribute a better scan", systemImage: "camera.viewfinder")
                        .font(.caption)
                        .foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                #endif

            } else {
                #if os(iOS)
                // No scan yet — invite them to be first
                Button {
                    DS.Haptics.play(.tap)
                    showingScan = true
                } label: {
                    modelRow(icon: "camera.viewfinder", title: "Scan This Building", subtitle: "Be the first to add a 3D model")
                }
                .buttonStyle(.plain)
                #endif
            }
        }
    }

    // MARK: - Look Around button
    var lookAroundButton: some View {
        Button {
            DS.Haptics.play(.tap)
            showingLookAround = true
        } label: {
            #if os(macOS)
            // On Mac this opens the Apple Maps app, so the label says so
            Label("Open in Maps", systemImage: "arrow.up.forward.app")
            #else
            Label("Look Around", systemImage: "binoculars.fill")
            #endif
        }
        .buttonStyle(DSActionTileStyle(tint: brandColor, isHighContrast: isHighContrast))
        .accessibilityLabel("Look Around — street-level view near \(building.displayName)")
        #if os(macOS)
        .accessibilityHint("Opens Apple Maps")
        .help(LandmarkLookAround.macHelp)
        #else
        .accessibilityHint("Opens Apple Maps Look Around viewer")
        #endif
    }

    // MARK: - Report Issue
    var reportIssueButton: some View {
        Group {
            if let url = FeedbackMail.building(building, in: viewModel.city) {
                Link(destination: url) {
                    HStack(spacing: DS.Space.xs) {
                        Image(systemName: "flag")
                            .font(.caption)
                        Text("Report an issue with this building")
                            .font(.caption)
                    }
                    .foregroundColor(isHighContrast ? .primary : .secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, DS.Space.s)
                }
                .accessibilityLabel("Report an issue with \(building.displayName)")
                .accessibilityHint("Opens your email app")
            }
        }
    }
}

// MARK: - Fact chip layout

/// Lays chips out left to right and wraps to a new line when the next one doesn't fit.
/// A chip wider than the whole row is offered the row's width, so it truncates instead
/// of pushing the page wider.
private struct ChipFlowLayout: Layout {
    var spacing: CGFloat = DS.Space.s

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, maxWidth: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(subviews, maxWidth: bounds.width)
        for (index, subview) in subviews.enumerated() {
            let frame = result.frames[index]
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, maxWidth: CGFloat) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0

        for subview in subviews {
            var size = subview.sizeThatFits(.unspecified)
            if size.width > maxWidth {
                size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            }
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (frames, CGSize(width: widest, height: y + rowHeight))
    }
}

// MARK: - Building Note Field

private struct BuildingNoteField: View {
    let buildingID: String
    @Binding var noteText: String
    var isHighContrast = false
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("My Note", systemImage: "note.text", isHighContrast: isHighContrast)

            TextField("Add a personal memory…", text: $noteText, axis: .vertical)
                .font(.subheadline)
                .lineLimit(3, reservesSpace: false)
                .focused($isFocused)
                .padding(DS.Space.m)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                        .fill(isHighContrast ? Color.clear : DS.Palette.cardBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                        .stroke(isFocused ? (isHighContrast ? Color.primary : DS.Palette.accent)
                                          : Color.primary.opacity(isHighContrast ? 1 : DS.Opacity.o15),
                                lineWidth: isHighContrast ? 2 : 1)
                )
                .onChange(of: isFocused) { _, focused in
                    if !focused {
                        GlobalProgressManager.shared.saveNote(noteText, for: buildingID)
                    }
                }
        }
    }
}

// MARK: - Look Around sheet + viewer

private struct LookAroundSheet: View {
    let scene: MKLookAroundScene
    let buildingName: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Look Around fills the screen; Done stays inside the safe area so the
        // status bar doesn't swallow taps on it when this is full screen.
        ZStack(alignment: .topTrailing) {
            LookAroundViewer(scene: scene)
                .ignoresSafeArea()

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.body.weight(.semibold))
                    .foregroundColor(.primary)
                    .padding(.horizontal, DS.Space.l)
                    .padding(.vertical, DS.Space.s)
                    .background(.regularMaterial, in: Capsule())
            }
            .padding(.top, DS.Space.m)
            .padding(.trailing, DS.Space.l)
        }
    }
}

private struct LookAroundViewer: UIViewControllerRepresentable {
    var scene: MKLookAroundScene

    func makeUIViewController(context: Context) -> MKLookAroundViewController {
        let vc = MKLookAroundViewController(scene: scene)
        vc.showsRoadLabels = true
        // The viewer runs under the status bar: Apple's "Look Around" badge would sit behind the clock
        vc.badgePosition = .bottomTrailing
        return vc
    }

    func updateUIViewController(_ vc: MKLookAroundViewController, context: Context) {
        // Only a different scene: setting it on every refresh resets where you've looked
        if vc.scene !== scene { vc.scene = scene }
    }
}

// MARK: - Open timing (Debug builds only)

#if DEBUG
import os

/// Debug-only timing for opening a landmark page: how long from its first `body` to being on
/// screen. Read it with `log stream --predicate 'category == "LandmarkOpen"'` (Console works too).
@MainActor
enum LandmarkOpenTiming {
    private static let log = Logger(subsystem: "Stamped", category: "LandmarkOpen")
    private static var started: [String: (wall: CFAbsoluteTime, cpu: Double)] = [:]

    /// The main thread's own CPU time, in seconds: tells work apart from waiting
    private static var threadCPU: Double {
        var time = timespec()
        clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
        return Double(time.tv_sec) + Double(time.tv_nsec) / 1e9
    }

    /// Called from `body`: notes the first time this landmark's page is built
    static func bodyStarted(_ id: String) {
        if started[id] == nil { started[id] = (CFAbsoluteTimeGetCurrent(), threadCPU) }
    }

    static func appeared(_ id: String) {
        guard let start = started.removeValue(forKey: id) else { return }
        let wall = Int((CFAbsoluteTimeGetCurrent() - start.wall) * 1000)
        let cpu = Int((threadCPU - start.cpu) * 1000)
        log.notice("\(id, privacy: .public): body to on screen \(wall) ms, main thread busy \(cpu) ms of it")
    }
}
#endif
