//
//  BridgesCollection.swift
//  Stamped! A City Passport
//
//  "Cross the Bridge" on the home screen: a card that opens a list of every
//  bridge with a 3D crossing (Resources/BridgeCrossings.json). "Cross it" opens
//  that city's map and starts the drive; finished drives are ticked off here
//  and count toward the Bridge Crosser badge. Not on Vision Pro, which has no
//  3D city map (CityMapView isn't in the Tally-AVP target).
//

import SwiftUI

// MARK: - Data

/// A crossable bridge with its landmark, city and deck length
struct CrossableBridge: Identifiable {
    let building: Building
    let city: CityLocation.City
    let crossing: BridgeCrossing
    var id: String { building.id }

    /// Every bridge in BridgeCrossings.json the registry knows, by name
    static let all: [CrossableBridge] = {
        let ids = BridgeCrossing.bridgeIDs
        var bridges: [CrossableBridge] = []
        for (city, buildings) in BuildingRegistry.data {
            for building in buildings where ids.contains(building.id) {
                if let crossing = BridgeCrossing.crossing(for: building.id) {
                    bridges.append(CrossableBridge(building: building, city: city, crossing: crossing))
                }
            }
        }
        return bridges.sorted { $0.building.displayName.localizedStandardCompare($1.building.displayName) == .orderedAscending }
    }()

    /// The deck's length in km or miles (m or ft when short), as the visitor's region
    /// measures roads; two significant digits, so "1,600 ft", not "1,638.3 ft"
    var lengthText: String {
        Measurement(value: crossing.length, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road, numberFormatStyle: .number.precision(.significantDigits(1...2))))
    }
}

// MARK: - Home card

struct BridgesCard: View {
    var isHighContrast = false
    /// Space above the card
    var topGap: CGFloat = 0
    let onOpen: () -> Void

    @ObservedObject private var progress = GlobalProgressManager.shared

    var body: some View {
        let total = CrossableBridge.all.count
        let crossed = CrossableBridge.all.filter { progress.hasCrossedBridge($0.id) }.count
        // A tap gesture, not a Button: every Button in a List row fires on any tap in the row
        VStack(alignment: .leading, spacing: DS.Space.m) {
            HStack {
                DSSectionHeader("Cross the Bridge", systemImage: "car.side.fill", isHighContrast: isHighContrast)
                Spacer(minLength: DS.Space.s)
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(isHighContrast ? .primary : .secondary)
                    .accessibilityHidden(true)
            }
            Text("Drive across famous bridges on the 3D map, from the Golden Gate to the Mackinac Bridge.")
                .font(.footnote)
                .foregroundStyle(isHighContrast ? .primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(String(localized: "\(crossed) of \(total) bridges crossed"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isHighContrast ? .primary : .secondary)
                ProgressView(value: Double(crossed), total: Double(max(total, 1)))
                    .tint(isHighContrast ? .primary : DS.Palette.accent)
            }
        }
        .dsCard(isHighContrast: isHighContrast)
        .padding(.top, topGap)
        .contentShape(Rectangle())
        .onTapGesture { onOpen() }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen() }
    }
}

// MARK: - The list

struct BridgesSheet: View {
    var isHighContrast = false

    @ObservedObject private var progress = GlobalProgressManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var bridgeToCross: CrossableBridge?

    var body: some View {
        let bridges = CrossableBridge.all
        let crossed = bridges.filter { progress.hasCrossedBridge($0.id) }.count
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.m) {
                    Text(String(localized: "\(crossed) of \(bridges.count) bridges crossed"))
                        .font(.subheadline)
                        .foregroundStyle(isHighContrast ? .primary : .secondary)
                    VStack(spacing: isHighContrast ? DS.Space.m : DS.Space.none) {
                        ForEach(bridges) { bridge in
                            row(bridge)
                            if !isHighContrast && bridge.id != bridges.last?.id {
                                Divider().padding(.leading, (DS.Space.rowIndent + DS.Space.xlPlus))
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .dsCard(padding: isHighContrast ? DS.Space.m : 0, isHighContrast: isHighContrast)
                }
                .padding(DS.Space.page)
            }
            .background(DS.Palette.pageBackground)
            .navigationTitle("Cross the Bridge")
            #if !os(macOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                AppToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
        .fullScreenCover(item: $bridgeToCross) { bridge in
            BridgeCrossingMap(bridge: bridge)
        }
    }

    private func row(_ bridge: CrossableBridge) -> some View {
        let isCrossed = progress.hasCrossedBridge(bridge.id)
        return HStack(spacing: DS.Space.m) {
            WikiBuildingPhoto(building: bridge.building, height: 56)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: DS.Radius.small))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(bridge.building.displayName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: "\(bridge.city.displayName) · \(bridge.lengthText)")
                    .font(.caption)
                    .foregroundStyle(isHighContrast ? .primary : .secondary)
                if isCrossed {
                    Label("Crossed", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isHighContrast ? .primary : DS.Palette.accent)
                }
            }
            Spacer(minLength: DS.Space.s)
            Button {
                DS.Haptics.play(.selection)
                bridgeToCross = bridge
            } label: {
                Text(isCrossed ? "Cross again" : "Cross it")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .buttonStyle(.borderedProminent)
            .tint(isHighContrast ? .primary : DS.Palette.accent)
            .accessibilityHint(Text(bridge.building.displayName))
        }
        .padding(DS.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - The map

/// The bridge's city map, starting the crossing as it opens. The city page normally
/// owns the map's view model; opened from the list there is none, so this keeps its own.
private struct BridgeCrossingMap: View {
    let bridge: CrossableBridge
    @StateObject private var viewModel: CityDetailViewModel

    init(bridge: CrossableBridge) {
        self.bridge = bridge
        _viewModel = StateObject(wrappedValue: CityDetailViewModel(city: bridge.city))
    }

    var body: some View {
        NavigationStack {
            CityMapView(buildings: viewModel.city.buildings, cityName: viewModel.city.name,
                        viewModel: viewModel, bridgeToCross: bridge.id)
        }
    }
}
