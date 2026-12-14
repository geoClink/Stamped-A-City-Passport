//
//  MyTripsView.swift
//  Stamped! A City Passport
//
//  Every trip in one place, opened from the home screen: trips planned
//  anywhere in the world, then trips in Stamped cities grouped by city.
//  "New Trip Anywhere" lives here. Same split layout as TripPlannerView.
//  College road trips (made from My College List) get their own section.
//

import SwiftUI

struct MyTripsView: View {
    @ObservedObject private var store = TripStore.shared
    @ObservedObject private var navManager = NavigationManager.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage("high_contrast_mode") private var isHighContrast = false

    @State private var selectedTripID: String?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    /// Which column iPhone shows first: the trip itself when opened on one, else the list.
    @State private var compactColumn: NavigationSplitViewColumn = .sidebar
    @State private var showingAreaSearch = false

    /// Pass a trip id to open My Trips on that trip (used by "Plan a College Road Trip").
    init(initialTripID: String? = nil) {
        _selectedTripID = State(initialValue: initialTripID)
        _compactColumn = State(initialValue: initialTripID == nil ? .sidebar : .detail)
    }

    /// Listed-city trips grouped by city, cities in A–Z order.
    private var cityGroups: [(city: CityLocation.City, trips: [Trip])] {
        var groups: [CityLocation.City: [Trip]] = [:]
        for trip in store.trips {
            if let city = trip.listedCity {
                groups[city, default: []].append(trip)
            }
        }
        return groups
            .map { (city: $0.key, trips: $0.value) }
            .sorted { $0.city.name < $1.city.name }
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility, preferredCompactColumn: $compactColumn) {
            tripList
                .macContentButtonStyle()
        } detail: {
            Group {
                if let selectedTripID, let trip = store.trip(withID: selectedTripID) {
                    tripDetail(trip)
                        // A fresh view per trip, so edit mode and sheets don't carry over
                        .id(selectedTripID)
                } else {
                    ContentUnavailableView(
                        "No Trip Selected",
                        systemImage: "map",
                        description: Text("Pick a trip or plan a new one anywhere.")
                    )
                }
            }
            .macContentButtonStyle()
        }
        // Mac: the split view's sidebar button gets the normal round toolbar look
        .macToolbarButtonStyle()
        .navigationSplitViewStyle(.balanced)
        .tint(DS.Palette.accent)
        .sheet(isPresented: $showingAreaSearch) {
            AreaSearchSheet { trip in
                selectedTripID = trip.id
            }
            // A search with a long list of results: a big sheet on iPad
            .dsLargeSheet()
        }
        // File > New Trip (Command-N): a new trip anywhere while My Trips is frontmost
        .focusedSceneValue(\.newTripAction, NewTripAction { showingAreaSearch = true })
        // New Trip from the main window opens My Trips first, then asks for the place here
        .onAppear(perform: startRequestedNewTrip)
        .onChange(of: navManager.newTripRequested) { _, requested in
            if requested { startRequestedNewTrip() }
        }
    }

    private func startRequestedNewTrip() {
        guard navManager.newTripRequested else { return }
        navManager.newTripRequested = false
        showingAreaSearch = true
    }

    // MARK: - Trip list

    private var tripList: some View {
        List(selection: $selectedTripID) {
            if store.trips.isEmpty {
                ContentUnavailableView {
                    Label("No Trips Yet", systemImage: "suitcase")
                } description: {
                    Text("Plan a trip in a Stamped city from its page, or anywhere in the world from here.")
                } actions: {
                    Button("New Trip Anywhere") { showingAreaSearch = true }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
                .listRowBackground(Color.clear)
            }

            let roadTrips = store.collegeRoadTrips
            if !roadTrips.isEmpty {
                Section {
                    tripRows(roadTrips, showsPlace: true)
                } header: {
                    DSSectionHeader("College Road Trips", systemImage: "car.fill", isHighContrast: isHighContrast)
                }
            }

            let anywhereTrips = store.anywhereTrips
            if !anywhereTrips.isEmpty {
                Section {
                    tripRows(anywhereTrips, showsPlace: true)
                } header: {
                    DSSectionHeader("Anywhere", systemImage: "globe.americas.fill", isHighContrast: isHighContrast)
                }
            }

            ForEach(cityGroups, id: \.city) { group in
                Section {
                    tripRows(group.trips, showsPlace: false)
                } header: {
                    // Interpolated so the city name shows as is, not looked up as a key
                    DSSectionHeader("\(group.city.displayName)", systemImage: "building.2.fill", isHighContrast: isHighContrast)
                }
            }
        }
        .navigationTitle("My Trips")
        .navigationBarTitleDisplayMode(.inline)
        #if os(macOS)
        // The Mac's default sidebar is too narrow for trip names and their days and stops
        .navigationSplitViewColumnWidth(min: 280, ideal: 320, max: 440)
        #endif
        .toolbar {
            #if !os(macOS)
            // On the Mac My Trips is its own window, closed with the window's close button
            // Trailing, like the other modals' Done buttons
            AppToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .closesWithCommandW()
            }
            #endif
            AppToolbarItem(placement: .primaryAction) {
                Button {
                    showingAreaSearch = true
                } label: {
                    Label("New Trip Anywhere", systemImage: "plus")
                }
            }
        }
    }

    private func tripRows(_ trips: [Trip], showsPlace: Bool) -> some View {
        ForEach(trips) { trip in
            NavigationLink(value: trip.id) {
                TripSummaryRow(trip: trip, showsPlace: showsPlace)
            }
            // Mac and iPad: drop a landmark here to add it to the trip's last day
            .acceptsLandmarkDrops(onto: trip)
        }
        .onDelete { offsets in
            for index in offsets {
                deleteTrip(trips[index].id)
            }
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private func tripDetail(_ trip: Trip) -> some View {
        if let city = trip.listedCity {
            ListedCityTripDetail(tripID: trip.id, city: city)
        } else {
            // No city page behind an anywhere trip, so no view model (and no 3D tour)
            TripDetailView(tripID: trip.id, viewModel: nil)
        }
    }

    private func deleteTrip(_ tripID: String) {
        if selectedTripID == tripID { selectedTripID = nil }
        store.deleteTrip(tripID)
    }
}

/// A Stamped-city trip opened from My Trips. The city page normally owns the
/// view model, so this view makes one and keeps it.
private struct ListedCityTripDetail: View {
    let tripID: String
    // @StateObject creates the view model once and keeps it across redraws,
    // like a property SwiftUI stores for you (a plain `let` would rebuild it every time).
    @StateObject private var viewModel: CityDetailViewModel

    init(tripID: String, city: CityLocation.City) {
        self.tripID = tripID
        _viewModel = StateObject(wrappedValue: CityDetailViewModel(city: city))
    }

    var body: some View {
        TripDetailView(tripID: tripID, viewModel: viewModel)
    }
}

#Preview {
    MyTripsView()
}
