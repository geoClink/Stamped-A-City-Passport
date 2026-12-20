import SwiftUI
import MapKit

struct WorldMapView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(macOS)
    // The main window's navigation, so "View City" can open the city there
    @EnvironmentObject private var navManager: NavigationManager
    #endif
    @ObservedObject private var progress = GlobalProgressManager.shared
    @StateObject private var cityVM = CityViewModel()

    @State private var selectedCity: CityLocation.City?
    @State private var cityDetailToShow: CityLocation.City?
    @State private var cameraPosition = MapCameraPosition.region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 20, longitude: 15),
            span: MKCoordinateSpan(latitudeDelta: 130, longitudeDelta: 280)
        )
    )

    /// What the map shows now and how wide it is, for grouping pins that would overlap.
    @State private var visibleRegion: MKCoordinateRegion?
    @State private var mapWidth: CGFloat = 0

    private var cities: [CityLocation.City] { cityVM.allCities }

    private static func coordinate(of city: CityLocation.City) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: city.coordinate.lat, longitude: city.coordinate.lon)
    }

    /// Pins grouped into numbered bubbles when zoomed out. The selected city
    /// always keeps its own pin, so its callout never points at a bubble.
    private var clusters: [MapCluster<CityLocation.City>] {
        let others = cities.filter { $0 != selectedCity }
        var result = MapClusterer.clusters(
            of: others,
            coordinateOf: Self.coordinate(of:),
            region: visibleRegion,
            mapWidth: mapWidth
        )
        if let selectedCity, cities.contains(selectedCity) {
            result.append(MapCluster(items: [selectedCity], coordinate: Self.coordinate(of: selectedCity)))
        }
        return result
    }

    private func isVisited(_ city: CityLocation.City) -> Bool {
        city.buildings.contains { progress.visitedIDs.contains($0.id) }
    }

    private func visitedStampCount(_ city: CityLocation.City) -> Int {
        city.buildings.filter { progress.visitedIDs.contains($0.id) }.count
    }

    /// Real cities only; campuses are counted on their own, so the total is 140, not 241
    private var visitedCityCount: Int {
        CityLocation.City.cityCases.filter { isVisited($0) }.count
    }

    private var visitedCampusCount: Int {
        CityLocation.City.campusCases.filter { isVisited($0) }.count
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                map

                VStack(spacing: DS.Space.none) {
                    Spacer()
                    if let city = selectedCity {
                        cityCallout(city: city)
                            // Slides up, or just fades in with Reduce Motion
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                    statsBar
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("World Map")
            .navigationBarTitleDisplayMode(.inline)
            #if !os(macOS)
            // On the Mac the map is its own window, closed with the window's close button
            .toolbar {
                AppToolbarItem(placement: .closeSheet) {
                    Button("Done") { dismiss() }
                        .closesWithCommandW()
                        .fontWeight(.semibold)
                        .foregroundStyle(DS.Palette.accent)
                }
            }
            #endif
            #if os(iOS)
            // A whole city page: a sheet on iPhone, full screen on iPad
            // (in an iPad sheet it was squeezed into a small centered window)
            .sheet(item: cityPageBinding(fullScreen: false)) { cityPage($0) }
            .fullScreenCover(item: cityPageBinding(fullScreen: true)) { cityPage($0) }
            #else
            .sheet(item: $cityDetailToShow) { cityPage($0) }
            #endif
        }
    }

    private func cityPage(_ city: CityLocation.City) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.none) {
                    CityDetailView(city: city)
                }
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle(city.displayName)
            .navigationBarTitleDisplayMode(.inline)
            #if os(iOS)
            // Full screen can't be swiped away, so it needs a way back to the map
            .toolbar {
                AppToolbarItem(placement: .topBarLeading) {
                    Button("Done") { cityDetailToShow = nil }
                        .fontWeight(.semibold)
                        .foregroundStyle(DS.Palette.accent)
                }
            }
            #endif
        }
    }

    #if os(iOS)
    /// Shows the city page in the sheet (iPhone) or the full-screen cover (iPad), never both.
    private func cityPageBinding(fullScreen: Bool) -> Binding<CityLocation.City?> {
        Binding(
            get: { (sizeClass == .regular) == fullScreen ? cityDetailToShow : nil },
            set: { cityDetailToShow = $0 }
        )
    }
    #endif

    // MARK: - Map

    private var map: some View {
        Map(position: $cameraPosition) {
            ForEach(clusters) { cluster in
                if cluster.isCluster {
                    Annotation("", coordinate: cluster.coordinate, anchor: .center) {
                        MapClusterBubble(count: cluster.items.count, anyVisited: cluster.items.contains(where: isVisited))
                            .onTapGesture { zoom(into: cluster) }
                    }
                    .annotationTitles(.hidden)
                } else {
                    let city = cluster.items[0]
                    let visited = isVisited(city)
                    let isSelected = selectedCity == city

                    Annotation(city.displayName, coordinate: cluster.coordinate, anchor: .bottom) {
                        CityMapPin(visited: visited, isSelected: isSelected)
                            .onTapGesture {
                                DS.Haptics.play(.tap)
                                withAnimation(DS.Motion.snappy) {
                                    selectedCity = (selectedCity == city) ? nil : city
                                }
                            }
                            // The pin is only shapes and its title is hidden, so VoiceOver needs the name here
                            .accessibilityLabel(Text(city.displayName))
                            .accessibilityValue(visited ? Text("Visited") : Text("Not yet visited"))
                            .accessibilityHint(isSelected ? Text("Hides this city's card") : Text("Shows this city's card"))
                            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                    }
                    .annotationTitles(.hidden)
                }
            }
        }
        // Regroup the pins once the map stops moving
        .onMapCameraChange(frequency: .onEnd) { context in
            visibleRegion = context.region
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { mapWidth = $0 }
        .mapStyle(.standard(elevation: .realistic))
        .onTapGesture {
            withAnimation(DS.Motion.Spring.r30d80) {
                selectedCity = nil
            }
        }
    }

    /// Tapping a bubble zooms in until its pins come apart.
    private func zoom(into cluster: MapCluster<CityLocation.City>) {
        DS.Haptics.play(.tap)
        let region = cluster.zoomRegion(coordinateOf: Self.coordinate(of:), minimumSpan: 0.6)
        // With Reduce Motion the map jumps straight there
        withAnimation(reduceMotion ? nil : DS.Motion.Ease.inOut60) {
            cameraPosition = .region(region)
        }
    }

    // MARK: - City Callout

    @ViewBuilder
    private func cityCallout(city: CityLocation.City) -> some View {
        let visited = isVisited(city)
        let stamped = visitedStampCount(city)
        let total = city.buildings.count

        VStack(spacing: DS.Space.none) {
            calloutHeaderLayout {
                ZStack {
                    Circle()
                        .fill(visited ? DS.Palette.accent.opacity(DS.Opacity.o15) : DS.Palette.insetFill)
                        .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                    // Empty stamp slot until visited, like the landmark rows
                    Image(systemName: visited ? "checkmark.seal.fill" : "seal")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(visited ? DS.Palette.accent : Color.secondary)
                }
                // The stamp count below already says whether the city is visited
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: DS.Space.micro) {
                    // Serif for destination names, as on the city page
                    Text(city.displayName)
                        .font(DS.Typography.display(.headline))
                        .foregroundStyle(.primary)
                    Text(city.country.localizedName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // No Spacer when stacked: a vertical one would stretch the card up the screen
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer()
                }

                VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: DS.Space.xxs) {
                    Text("\(stamped)/\(total)")
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(visited ? DS.Palette.accent : Color.secondary)
                    Text("stamps")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                // "3 of 12 stamps" rather than "3 slash 12, stamps"
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(stamped) of \(total)") + Text(verbatim: " ") + Text("stamps"))
            }
            .accessibilityElement(children: .combine)
            .padding(.horizontal, DS.Space.l)
            .padding(.top, DS.Space.m)
            .padding(.bottom, DS.Space.m)

            Divider().padding(.horizontal, DS.Space.l)

            Button {
                DS.Haptics.play(.tap)
                #if os(macOS)
                // Mac: show the city in the main window, like picking it in the sidebar,
                // and close the map so the main window comes forward
                navManager.spotlightCity = city
                dismiss()
                #else
                cityDetailToShow = city
                #endif
            } label: {
                HStack {
                    Text("View City")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(DS.Palette.accent)
                .padding(.horizontal, DS.Space.l)
                .padding(.vertical, DS.Space.m)
                .frame(minHeight: DS.Size.tapTarget)
                .contentShape(Rectangle())
            }
        }
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .fill(DS.Palette.cardBackground)
        )
        // Floating over the map is the one place a card keeps a shadow (style guide)
        .dsShadow(.floating)
        .macReadableWidth(560)
        .padding(.horizontal, DS.Space.l)
        .padding(.bottom, DS.Space.s)
        // Tapping the map closes the card; VoiceOver's two-finger scrub does the same
        .accessibilityAction(.escape) {
            withAnimation(DS.Motion.standard) { selectedCity = nil }
        }
    }

    /// Icon, name and stamp count side by side; stacked at accessibility text sizes,
    /// where the name would otherwise be squeezed to a word per line.
    private var calloutHeaderLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.s))
            : AnyLayout(HStackLayout(spacing: DS.Space.l))
    }

    // MARK: - Stats Bar

    private func statCount(_ visited: Int, of total: Int, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xxs) {
            HStack(alignment: .lastTextBaseline, spacing: DS.Space.xs) {
                Text("\(visited)")
                    .font(.title2.bold())
                    .foregroundStyle(DS.Palette.accent)
                Text("/ \(total)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        // One element: "cities visited, 12 of 140"
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text("\(visited) of \(total)"))
    }

    /// The two counts side by side, or stacked at accessibility text sizes.
    private var statsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.s))
            : AnyLayout(HStackLayout(spacing: DS.Space.xl))
    }

    private var statsBar: some View {
        // Counts on top, the pin key underneath, so neither gets squeezed
        VStack(alignment: .leading, spacing: DS.Space.sPlus) {
            statsLayout {
                statCount(visitedCityCount, of: CityLocation.City.cityCases.count, label: "cities visited")
                statCount(visitedCampusCount, of: CityLocation.City.campusCases.count, label: "campuses visited")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: DS.Space.l) {
                pinLegend(visited: true, label: "Visited")
                pinLegend(visited: false, label: "Not yet")
            }
        }
        .padding(.horizontal, DS.Space.l)
        .padding(.vertical, DS.Space.m)
        .background(.ultraThinMaterial)
        .safeAreaPadding(.bottom)
    }

    private func pinLegend(visited: Bool, label: LocalizedStringKey) -> some View {
        HStack(spacing: DS.Space.xsPlus) {
            ZStack {
                Circle()
                    .fill(visited ? DS.Palette.accent : Color.white)
                    .frame(width: DS.Size.s12, height: DS.Size.s12)
                    .overlay(
                        Circle().stroke(
                            visited ? Color.white : Color(UIColor.systemGray2),
                            lineWidth: visited ? 2 : 1.5
                        )
                    )
                    .shadow(color: .black.opacity(DS.Opacity.o20), radius: 1, x: 0, y: 1)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Map Pin

private struct CityMapPin: View {
    let visited: Bool
    let isSelected: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if visited {
                // Solid orange with white border — pops on any map background
                Circle()
                    .fill(DS.Palette.accent)
                    .frame(width: isSelected ? DS.Size.s20 : DS.Size.s14, height: isSelected ? DS.Size.s20 : DS.Size.s14)
                    .overlay(
                        Circle().stroke(Color.white, lineWidth: 2.5)
                    )
                    .dsShadow(.pin)
            } else {
                // Hollow white with gray outline — clearly "not yet"
                Circle()
                    .fill(Color.white)
                    .frame(width: isSelected ? DS.Size.s16 : DS.Size.s10, height: isSelected ? DS.Size.s16 : DS.Size.s10)
                    .overlay(
                        Circle().stroke(Color(UIColor.systemGray2), lineWidth: 1.5)
                    )
                    .shadow(color: .black.opacity(DS.Opacity.o20), radius: 1, x: 0, y: 1)
            }

            if isSelected {
                Circle()
                    .stroke(visited ? DS.Palette.accent : Color(UIColor.systemGray2), lineWidth: 2)
                    .frame(width: visited ? DS.Size.s30 : DS.Size.s24, height: visited ? DS.Size.s30 : DS.Size.s24)
                    .opacity(DS.Opacity.o50)
            }
        }
        .animation(reduceMotion ? nil : DS.Motion.Spring.r30d70, value: isSelected)
        // Only shapes inside, so make the pin itself the VoiceOver element (labelled where it's used)
        .accessibilityElement()
    }
}
