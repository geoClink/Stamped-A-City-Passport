//
//  CityItineraryView.swift
//  Stamped! A City Passport
//

import SwiftUI

// MARK: - Root View

struct CityItineraryView: View {
    let city: CityLocation.City
    @StateObject private var service = ItineraryService()
    @State private var dayCount = 3
    @AppStorage("high_contrast_mode") var manualHighContrast = false
    @Environment(\.colorSchemeContrast) var systemContrast
    var isHighContrast: Bool { manualHighContrast || systemContrast == .increased }
    var brandColor: Color { isHighContrast ? .primary : DS.Palette.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("ARCHITECTURAL ITINERARY", systemImage: "map", isHighContrast: isHighContrast)
                .dsPageMargin()
            dayPicker
            Group {
                switch service.state {
                case .idle, .loading:
                    ItineraryLoadingView(brandColor: brandColor)
                case .error(let message):
                    ItineraryErrorView(message: message, brandColor: brandColor) {
                        service.clearCache(for: city.rawValue)
                        service.generateItinerary(for: city.rawValue, days: dayCount)
                    }
                case .loaded where service.itinerary.isEmpty:
                    DSEmptyState(
                        title: Text("No walk planned yet"),
                        message: Text("There weren't enough mapped landmarks to build a route for these days."),
                        systemImage: "map",
                        actionTitle: Text("Try Again"),
                        action: {
                            service.clearCache(for: city.rawValue)
                            service.generateItinerary(for: city.rawValue, days: dayCount)
                        },
                        isHighContrast: isHighContrast
                    )
                case .loaded:
                    if #available(iOS 26.0, *) {
                        CityItineraryIntelligenceView(city: city, service: service, brandColor: brandColor)
                    } else {
                        CityItineraryBasicView(city: city, service: service, brandColor: brandColor)
                    }
                }
            }
        }
        .padding(.bottom, DS.Space.section)
        .onAppear {
            service.generateItinerary(for: city.rawValue, days: dayCount)
        }
        .onChange(of: dayCount) { _, newCount in
            service.clearCache(for: city.rawValue)
            service.generateItinerary(for: city.rawValue, days: newCount)
        }
    }

    private var dayPicker: some View {
        HStack(spacing: DS.Space.m) {
            Text("Days")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
            Picker("Days", selection: $dayCount) {
                ForEach(1...7, id: \.self) { n in Text("\(n)").tag(n) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .dsPageMargin()
    }
}

// MARK: - Apple Intelligence Version (iOS 26+)

@available(iOS 26.0, *)
struct CityItineraryIntelligenceView: View {
    let city: CityLocation.City
    @ObservedObject var service: ItineraryService
    let brandColor: Color
    @StateObject private var narrativeService = ItineraryNarrativeService()
    @StateObject private var mealService = MealRecommendationService()

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            Group {
                if narrativeService.isGenerating {
                    HStack(spacing: DS.Space.xs) {
                        ProgressView().scaleEffect(0.6)
                        Text("Apple Intelligence")
                            .font(.caption2)
                            .foregroundColor(brandColor)
                    }
                    .accessibilityElement(children: .combine)
                } else if narrativeService.generationFailed {
                    Label("AI unavailable", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .dsPageMargin()
            .padding(.bottom, DS.Space.s)

            VStack(alignment: .leading, spacing: DS.Space.none) {
                ForEach(Array(service.itinerary.enumerated()), id: \.offset) { dayIndex, stops in
                    ItineraryDaySection(
                        dayIndex: dayIndex,
                        stops: stops,
                        service: service,
                        narrativeService: narrativeService,
                        mealService: mealService,
                        isLast: dayIndex == service.itinerary.count - 1,
                        brandColor: brandColor
                    )
                }
            }
            .background(DS.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .dsPageMargin()
        }
        .onChange(of: service.itinerary) { _, newItinerary in
            guard !newItinerary.isEmpty else { return }
            Task {
                await narrativeService.generateAll(
                    itinerary: newItinerary,
                    buildings: service.buildings,
                    cityKey: city.rawValue
                )
                await mealService.generateMeals(
                    for: newItinerary,
                    buildings: service.buildings,
                    cityKey: city.rawValue
                )
            }
        }
        .onAppear {
            guard !service.itinerary.isEmpty else { return }
            Task {
                await narrativeService.generateAll(
                    itinerary: service.itinerary,
                    buildings: service.buildings,
                    cityKey: city.rawValue
                )
                await mealService.generateMeals(
                    for: service.itinerary,
                    buildings: service.buildings,
                    cityKey: city.rawValue
                )
            }
        }
    }
}

// MARK: - Basic Fallback Version

struct CityItineraryBasicView: View {
    let city: CityLocation.City
    @ObservedObject var service: ItineraryService
    let brandColor: Color
    @StateObject private var mealService = MealRecommendationService()

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            VStack(alignment: .leading, spacing: DS.Space.none) {
                ForEach(Array(service.itinerary.enumerated()), id: \.offset) { dayIndex, stops in
                    BasicDaySection(
                        dayIndex: dayIndex,
                        stops: stops,
                        service: service,
                        mealService: mealService,
                        brandColor: brandColor,
                        isLast: dayIndex == service.itinerary.count - 1
                    )
                }
            }
            .background(DS.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .dsPageMargin()
        }
        .onAppear {
            guard !service.itinerary.isEmpty else { return }
            Task {
                await mealService.generateMeals(
                    for: service.itinerary,
                    buildings: service.buildings,
                    cityKey: city.rawValue
                )
            }
        }
        .onChange(of: service.itinerary) { _, newItinerary in
            guard !newItinerary.isEmpty else { return }
            Task {
                await mealService.generateMeals(
                    for: newItinerary,
                    buildings: service.buildings,
                    cityKey: city.rawValue
                )
            }
        }
    }
}

// MARK: - Loading View

struct ItineraryLoadingView: View {
    let brandColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            VStack(spacing: DS.Space.l) {
                ProgressView().scaleEffect(0.9)
                Text("Planning your itinerary...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, DS.Space.hero)
            .background(DS.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .dsPageMargin()
        }
    }
}

// MARK: - Error View

struct ItineraryErrorView: View {
    let message: String
    let brandColor: Color
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            VStack(spacing: DS.Space.m) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.title)
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
                Text("Couldn't load itinerary")
                    .font(.subheadline).fontWeight(.semibold)
                Text(message)
                    .font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
                Button(action: onRetry) {
                    Text("Try Again")
                        .font(.caption).fontWeight(.semibold).foregroundColor(.white)
                        .padding(.horizontal, DS.Space.gutter).padding(.vertical, DS.Space.s)
                        .background(brandColor).cornerRadius(DS.Radius.pill)
                }
                .padding(.top, DS.Space.xs)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, DS.Space.hero)
            .background(DS.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .dsPageMargin()
        }
    }
}

// MARK: - Basic Day Section

struct BasicDaySection: View {
    let dayIndex: Int
    let stops: [PlannedStop]
    let service: ItineraryService
    @ObservedObject var mealService: MealRecommendationService
    let brandColor: Color
    let isLast: Bool

    @State private var isExpanded: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Rows slide down as a day opens, or just fade in with Reduce Motion.
    private var rowTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top))
    }

    init(dayIndex: Int, stops: [PlannedStop], service: ItineraryService, mealService: MealRecommendationService, brandColor: Color, isLast: Bool) {
        self.dayIndex = dayIndex
        self.stops = stops
        self.service = service
        self.mealService = mealService
        self.brandColor = brandColor
        self.isLast = isLast
        _isExpanded = State(initialValue: dayIndex == 0)
    }

    var buildings: [Building] { stops.compactMap { service.building(for: $0) } }

    var architectSpotlight: String? {
        var counts: [String: Int] = [:]
        for b in buildings {
            let architects = (b.knownArchitect ?? "")
                .components(separatedBy: CharacterSet(charactersIn: "/&"))
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty && $0.count > 3 }
            for a in architects { counts[a, default: 0] += 1 }
        }
        if let top = counts.max(by: { $0.value < $1.value }), top.value >= 2 {
            return "\(top.value) stops by \(top.key)"
        }
        return nil
    }

    var dominantEra: String {
        // A 0 (no build year) would drag the average back to "Medieval".
        let years = buildings.filter(\.hasKnownYear).map { $0.yearBuilt }
        guard !years.isEmpty, let avg = Optional(years.reduce(0, +) / years.count) else { return "" }
        switch avg {
        case ..<1400: return "Medieval"
        case 1400..<1600: return "Renaissance"
        case 1600..<1750: return "Baroque"
        case 1750..<1830: return "Neoclassical"
        case 1830..<1900: return "Victorian"
        case 1900..<1940: return "Art Deco"
        case 1940..<1970: return "Modernist"
        case 1970..<2000: return "Postmodern"
        default: return "Contemporary"
        }
    }

    var totalDayMins: Int {
        stops.reduce(0) { $0 + $1.visitDurationMins + $1.travelMinsFromPrev }
    }

    // Midday stop by arrival offset
    var lunchStop: Building? {
        let midStop = stops.min(by: { abs($0.arrivalOffsetMins - 180) < abs($1.arrivalOffsetMins - 180) })
        return midStop.flatMap { service.building(for: $0) }
    }

    var dayMeals: DayMeals? { mealService.mealsByDay[dayIndex + 1] }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            Button {
                withAnimation(DS.Motion.snappy) { isExpanded.toggle() }
                DS.Haptics.play(.tap)
            } label: {
                HStack(spacing: DS.Space.l) {
                    ZStack {
                        Circle()
                            .fill(isExpanded ? brandColor : brandColor.opacity(DS.Opacity.o30))
                            .frame(width: DS.Size.s40, height: DS.Size.s40)
                        Text("\(dayIndex + 1)")
                            .font(.headline).fontWeight(.bold).foregroundColor(.white)
                    }
                    // "Day 1" right beside it already says the number
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: DS.Space.xs) {
                        Text("Day \(dayIndex + 1)")
                            .font(.headline).fontWeight(.bold).foregroundColor(.primary)
                        HStack(spacing: DS.Space.s) {
                            Text("\(stops.count) stops").font(.caption).foregroundColor(.secondary)
                            Text("·").font(.caption).foregroundColor(.secondary).accessibilityHidden(true)
                            Text("\(totalDayMins / 60)h \(totalDayMins % 60)m").font(.caption).foregroundColor(.secondary)
                                .accessibilityLabel(Text(spokenDuration(minutes: totalDayMins)))
                            if !dominantEra.isEmpty {
                                Text("·").font(.caption).foregroundColor(.secondary).accessibilityHidden(true)
                                Text(dominantEra).font(.caption).fontWeight(.medium).foregroundColor(brandColor)
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold)).foregroundColor(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .animation(reduceMotion ? nil : DS.Motion.snappy, value: isExpanded)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.l)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))

            if isExpanded {
                HStack(spacing: DS.Space.s) {
                    if let spotlight = architectSpotlight {
                        InfoPill(icon: "pencil.and.ruler.fill", text: spotlight, brandColor: brandColor)
                    }
                    InfoPill(icon: "clock.fill", text: "Starts 9:00 AM", brandColor: brandColor)
                }
                .padding(.horizontal, DS.Space.l).padding(.bottom, DS.Space.m)
                .transition(rowTransition)

                TimelineBar(stops: stops, service: service, brandColor: brandColor)
                    .padding(.horizontal, DS.Space.l).padding(.bottom, DS.Space.m)
                    .transition(rowTransition)

                Divider().padding(.leading, DS.Space.l)

                ForEach(stops, id: \.id) { stop in
                    if let building = service.building(for: stop) {
                        BasicStopRow(
                            stop: stop,
                            building: building,
                            arrivalTime: service.formattedArrivalTime(offsetMins: stop.arrivalOffsetMins),
                            brandColor: brandColor,
                            isLast: stop.id == stops.last?.id,
                            isLunchStop: building.id == lunchStop?.id
                        )
                        .transition(rowTransition)
                    }
                }

                LiveMealsRow(dayMeals: dayMeals, isLoading: mealService.isLoading, brandColor: brandColor)
                    .transition(rowTransition)
            }
        }

        if !isLast { Divider() }
    }
}

/// "2 hours, 30 minutes" for VoiceOver, instead of "2h 30m" (read as "2 h 30 m").
private func spokenDuration(minutes: Int) -> String {
    Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .wide))
}

// MARK: - Info Pill

struct InfoPill: View {
    let icon: String
    let text: String
    let brandColor: Color

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            Image(systemName: icon).font(.caption2.weight(.semibold)).foregroundColor(brandColor)
                .accessibilityHidden(true)
            Text(text).font(.caption2.weight(.medium)).foregroundColor(.secondary)
        }
        .padding(.horizontal, DS.Space.s).padding(.vertical, DS.Space.xs)
        .background(brandColor.opacity(DS.Opacity.o8)).cornerRadius(DS.Radius.chip)
    }
}

// MARK: - Basic Stop Row

struct BasicStopRow: View {
    let stop: PlannedStop
    let building: Building
    let arrivalTime: String
    let brandColor: Color
    let isLast: Bool
    let isLunchStop: Bool

    /// The directions button grows with the text size
    @ScaledMetric(relativeTo: .title3) private var directionsIconSize: CGFloat = 22

    var buildingTypeIcon: String {
        let use = building.newUse.lowercased()
        if use.contains("museum") { return "photo.on.rectangle" }
        if use.contains("church") || use.contains("cathedral") || use.contains("mosque") { return "building.columns.fill" }
        if use.contains("palace") || use.contains("castle") { return "crown.fill" }
        if use.contains("theatre") || use.contains("theater") || use.contains("opera") { return "music.mic" }
        if use.contains("hotel") { return "bed.double.fill" }
        if use.contains("library") { return "books.vertical.fill" }
        if use.contains("office") || use.contains("commercial") { return "briefcase.fill" }
        return "building.2.fill"
    }

    var shortDescription: String {
        let use = building.newUse.isEmpty ? building.oldUse : building.newUse
        // Without this, a lake or mountain (year 0) would be labelled "Ancient".
        if !building.hasKnownYear { return use }
        if building.yearBuilt < 100 { return "\(use) · Ancient" }
        if building.yearBuilt < 1000 { return "\(use) · \(building.yearBuilt) AD" }
        return "\(use) · \(building.yearBuilt)"
    }

    var mapsURL: URL? {
        guard let lat = building.latitude, let lon = building.longitude else { return nil }
        let encoded = building.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "maps://?daddr=\(lat),\(lon)&q=\(encoded)&dirflg=w")
    }

    var body: some View {
        VStack(spacing: DS.Space.none) {
            HStack(alignment: .top, spacing: DS.Space.l) {
                // Time column: fixedSize keeps "10:15 AM" on one line, and the
                // min width lines the rows up while still growing with Dynamic Type
                VStack(alignment: .leading, spacing: DS.Space.xxs) {
                    Text(arrivalTime)
                        .font(.caption).fontWeight(.bold).foregroundColor(brandColor)
                        .lineLimit(1).fixedSize()
                    Text("\(stop.visitDurationMins)m")
                        .font(.caption2).foregroundColor(.secondary)
                        .lineLimit(1).fixedSize()
                }
                .frame(minWidth: DS.Size.s60, alignment: .leading)
                // "Arrive 10:15 AM, stay 45 minutes" rather than "45 m" (read as metres)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Arrive \(arrivalTime), stay \(stop.visitDurationMins) minutes"))
                .padding(.top, DS.Space.xs)

                ZStack {
                    RoundedRectangle(cornerRadius: DS.Radius.chip)
                        .fill(brandColor.opacity(DS.Opacity.o10)).frame(width: DS.Size.s32, height: DS.Size.s32)
                    Image(systemName: buildingTypeIcon)
                        .dsSymbolFont(DS.SymbolSize.compact, weight: .semibold).foregroundColor(brandColor)
                }
                .padding(.top, DS.Space.xxs)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    HStack(spacing: DS.Space.s) {
                        Text(building.displayName).font(.subheadline).fontWeight(.semibold).foregroundColor(.primary)
                        if isLunchStop {
                            Image(systemName: "fork.knife").font(.caption2).foregroundColor(brandColor)
                                .accessibilityLabel("Lunch stop")
                        }
                    }
                    Text(shortDescription).font(.caption).foregroundColor(.secondary)
                    if let style = building.displayStyle {
                        Text(style).font(.caption2).foregroundColor(.secondary.opacity(DS.Opacity.o70)).italic()
                    }
                    if stop.travelMinsFromPrev > 0 {
                        Label(
                            stop.requiresTransit ? "\(stop.travelMinsFromPrev) min · transit recommended" : "\(stop.travelMinsFromPrev) min walk",
                            systemImage: stop.requiresTransit ? "tram.fill" : "figure.walk"
                        )
                        .font(.caption2)
                        .foregroundColor(stop.requiresTransit ? .orange : .secondary)
                        .padding(.top, DS.Space.xxs)
                    }
                }
                // Name, description and walk time read as one stop
                .accessibilityElement(children: .combine)

                Spacer()

                if let url = mapsURL {
                    Link(destination: url) {
                        Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
                            .font(.system(size: directionsIconSize))
                            .foregroundColor(brandColor.opacity(DS.Opacity.o70))
                    }
                    .padding(.top, DS.Space.xxs)
                    .accessibilityLabel(Text("Walking directions to \(building.displayName)"))
                }
            }
            .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.m)

            if !isLast { Divider().padding(.leading, (DS.Space.rowIndent + DS.Space.xl + DS.Space.xxs)) }
        }
    }
}

// MARK: - Timeline Bar

struct TimelineBar: View {
    let stops: [PlannedStop]
    let service: ItineraryService
    let brandColor: Color

    // Sorted chronologically — same order as the arrow navigation.
    // Stops with no build year are left off the timeline.
    private var sorted: [Building] {
        stops.compactMap { service.building(for: $0) }
             .filter(\.hasKnownYear)
             .sorted { $0.yearBuilt < $1.yearBuilt }
    }

    @State private var selectedIndex: Int = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The tiny 9 pt labels still grow with the text size
    @ScaledMetric(relativeTo: .caption2) private var labelSize: CGFloat = 9

    private var selected: Building? {
        guard !sorted.isEmpty, sorted.indices.contains(selectedIndex) else { return nil }
        return sorted[selectedIndex]
    }

    private var yearRange: (min: Int, max: Int) {
        let years = sorted.map { $0.yearBuilt }
        return (years.min() ?? 0, years.max() ?? 2025)
    }

    private func position(for year: Int, in width: CGFloat) -> CGFloat {
        let range = yearRange
        let span = max(range.max - range.min, 1)
        return CGFloat(year - range.min) / CGFloat(span) * width
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Text("TIMELINE")
                .font(DS.Typography.label).foregroundColor(.secondary).tracking(1.2)
                .accessibilityAddTraits(.isHeader)

            // Dot track — dots are visual indicators; tapping still works where spacing allows
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(DS.Opacity.o15))
                        .frame(height: DS.Size.s4)
                        .frame(maxWidth: .infinity)

                    ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, building in
                        let x = position(for: building.yearBuilt, in: geo.size.width)
                        let isSelected = idx == selectedIndex

                        Button {
                            DS.Haptics.play(.tap)
                            withAnimation(DS.Motion.Spring.r25d70) {
                                selectedIndex = idx
                            }
                        } label: {
                            Circle()
                                .fill(isSelected ? brandColor : brandColor.opacity(DS.Opacity.o55))
                                .frame(width: isSelected ? DS.Size.s12 : DS.Size.s8, height: isSelected ? DS.Size.s12 : DS.Size.s8)
                                // Expand the tap area to 28pt so clustered dots are still hittable
                                .contentShape(Rectangle().size(CGSize(width: 28, height: 28))
                                    .offset(x: -10, y: -10))
                        }
                        .buttonStyle(.plain)
                        .offset(x: x - (isSelected ? 6 : 4), y: isSelected ? -4 : -2)
                        .animation(reduceMotion ? nil : DS.Motion.Spring.r25d70, value: isSelected)
                        .accessibilityLabel("\(String(building.yearBuilt)), \(building.displayName)")
                        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                    }
                }
                .frame(height: DS.Size.s4).padding(.top, DS.Space.s)
            }
            .frame(height: DS.Size.s16)

            HStack {
                Text(String(yearRange.min)).font(.system(size: labelSize)).foregroundColor(.secondary)
                Spacer()
                Text(String(yearRange.max)).font(.system(size: labelSize)).foregroundColor(.secondary)
            }
            // The dots above already give every year
            .accessibilityHidden(true)

            // Callout + prev/next navigation
            if let building = selected {
                HStack(spacing: DS.Space.s) {
                    // Prev
                    Button {
                        DS.Haptics.play(.tap)
                        withAnimation(DS.Motion.Spring.r25d80) {
                            selectedIndex = max(0, selectedIndex - 1)
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(selectedIndex == 0 ? .secondary.opacity(DS.Opacity.o40) : brandColor)
                            .frame(width: DS.Size.s28, height: DS.Size.s28)
                            .background(Circle().fill(Color.primary.opacity(DS.Opacity.o6)))
                    }
                    .buttonStyle(.plain)
                    .disabled(selectedIndex == 0)
                    .accessibilityLabel("Previous building")

                    // Building info
                    HStack(spacing: DS.Space.s) {
                        Circle().fill(brandColor).frame(width: DS.Size.s6, height: DS.Size.s6)
                        Text("\(String(building.yearBuilt)) · \(building.displayName)")
                            .font(.caption2).fontWeight(.semibold)
                            .foregroundColor(.primary)
                            // Wraps instead of cutting the name off with very large text
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                        Spacer()
                        Text("\(selectedIndex + 1) of \(sorted.count)")
                            .font(.caption2).foregroundColor(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .padding(.horizontal, DS.Space.m)
                    .padding(.vertical, DS.Space.s)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.chip).fill(brandColor.opacity(DS.Opacity.o10)))

                    // Next
                    Button {
                        DS.Haptics.play(.tap)
                        withAnimation(DS.Motion.Spring.r25d80) {
                            selectedIndex = min(sorted.count - 1, selectedIndex + 1)
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(selectedIndex == sorted.count - 1 ? .secondary.opacity(DS.Opacity.o40) : brandColor)
                            .frame(width: DS.Size.s28, height: DS.Size.s28)
                            .background(Circle().fill(Color.primary.opacity(DS.Opacity.o6)))
                    }
                    .buttonStyle(.plain)
                    .disabled(selectedIndex == sorted.count - 1)
                    .accessibilityLabel("Next building")
                }
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .onAppear {
            // Pre-select the first building so the callout is visible immediately
            selectedIndex = 0
        }
    }
}

// MARK: - Live Meals Row

struct LiveMealsRow: View {
    let dayMeals: DayMeals?
    let isLoading: Bool
    let brandColor: Color

    var body: some View {
        if isLoading && dayMeals == nil {
            DSLoadingRow(text: "Finding nearby restaurants...")
                .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.m)
        } else if let meals = dayMeals {
            // Meals sit in their own inset box, so they read apart from the day's stops
            VStack(alignment: .leading, spacing: DS.Space.m) {
                Label("Eat & Drink", systemImage: "fork.knife")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(brandColor)
                    .accessibilityAddTraits(.isHeader)
                MealTypeRow(label: "Breakfast", meals: meals.breakfast, brandColor: brandColor)
                MealTypeRow(label: "Lunch", meals: meals.lunch, brandColor: brandColor)
                MealTypeRow(label: "Dinner", meals: meals.dinner, brandColor: brandColor)
            }
            .padding(DS.Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                    .fill(DS.Palette.insetFill)
            )
            .padding(.horizontal, DS.Space.l)
            .padding(.vertical, DS.Space.m)
        }
    }
}

private struct MealTypeRow: View {
    let label: String
    let meals: [MealRecommendation]
    let brandColor: Color
    var body: some View {
        if !meals.isEmpty {
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                // Meal headings in the app's tracked label voice
                Text(LocalizedStringKey(label))
                    .font(DS.Typography.label)
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .foregroundColor(.secondary)
                ForEach(meals.prefix(2)) { meal in
                    if let url = meal.mapsURL {
                        Link(destination: url) {
                            HStack(spacing: DS.Space.s) {
                                VStack(alignment: .leading, spacing: DS.Space.hairline) {
                                    Text(meal.name)
                                        .font(.subheadline).foregroundColor(.primary)
                                        .multilineTextAlignment(.leading)
                                    Text(meal.category)
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer(minLength: DS.Space.s)
                                Image(systemName: "arrow.up.right")
                                    .font(.footnote.weight(.semibold)).foregroundColor(.secondary)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: DS.Size.tapTarget)
                            .contentShape(Rectangle())
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Day Section (iOS 26+)

@available(iOS 26.0, *)
struct ItineraryDaySection: View {
    let dayIndex: Int
    let stops: [PlannedStop]
    let service: ItineraryService
    @ObservedObject var narrativeService: ItineraryNarrativeService
    @ObservedObject var mealService: MealRecommendationService
    let isLast: Bool
    let brandColor: Color

    @State private var isExpanded: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Rows slide down as a day opens, or just fade in with Reduce Motion.
    private var rowTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top))
    }

    init(dayIndex: Int, stops: [PlannedStop], service: ItineraryService, narrativeService: ItineraryNarrativeService, mealService: MealRecommendationService, isLast: Bool, brandColor: Color) {
        self.dayIndex = dayIndex
        self.stops = stops
        self.service = service
        self.narrativeService = narrativeService
        self.mealService = mealService
        self.isLast = isLast
        self.brandColor = brandColor
        _isExpanded = State(initialValue: dayIndex == 0)
    }

    var totalDayMins: Int {
        stops.reduce(0) { $0 + $1.visitDurationMins + $1.travelMinsFromPrev }
    }

    var architectSpotlight: String? {
        let buildings = stops.compactMap { service.building(for: $0) }
        var counts: [String: Int] = [:]
        for b in buildings {
            let architects = (b.knownArchitect ?? "").components(separatedBy: "/").map { $0.trimmingCharacters(in: .whitespaces) }
            for a in architects { if !a.isEmpty { counts[a, default: 0] += 1 } }
        }
        if let top = counts.max(by: { $0.value < $1.value }), top.value >= 2 {
            return "\(top.value) stops designed by \(top.key)"
        }
        return nil
    }

    var dayMeals: DayMeals? { mealService.mealsByDay[dayIndex + 1] }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            Button {
                withAnimation(DS.Motion.snappy) { isExpanded.toggle() }
                DS.Haptics.play(.tap)
            } label: {
                HStack(spacing: DS.Space.l) {
                    ZStack {
                        Circle()
                            .fill(isExpanded ? brandColor : brandColor.opacity(DS.Opacity.o30))
                            .frame(width: DS.Size.s36, height: DS.Size.s36)
                        Text("\(dayIndex + 1)")
                            .font(.subheadline).fontWeight(.bold).foregroundColor(.white)
                    }
                    // "Day 1" right beside it already says the number
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: DS.Space.xxs) {
                        Text("Day \(dayIndex + 1)")
                            .font(.headline).fontWeight(.bold).foregroundColor(.primary)
                        HStack(spacing: DS.Space.s) {
                            Text("\(stops.count) stops").font(.caption).foregroundColor(.secondary)
                            Text("·").font(.caption).foregroundColor(.secondary).accessibilityHidden(true)
                            Text("\(totalDayMins / 60)h \(totalDayMins % 60)m").font(.caption).foregroundColor(.secondary)
                                .accessibilityLabel(Text(spokenDuration(minutes: totalDayMins)))
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold)).foregroundColor(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .animation(reduceMotion ? nil : DS.Motion.snappy, value: isExpanded)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.l)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))

            if isExpanded {
                if let narrative = narrativeService.dayNarratives[dayIndex + 1] {
                    Text(narrative)
                        .font(.subheadline).foregroundColor(.primary.opacity(DS.Opacity.o85))
                        .padding(DS.Space.l).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.tertiarySystemBackground)).cornerRadius(DS.Radius.medium)
                        .padding(.horizontal, DS.Space.l).padding(.bottom, DS.Space.m)
                        .transition(rowTransition)
                } else if narrativeService.isGenerating {
                    RoundedRectangle(cornerRadius: DS.Radius.small)
                        .fill(Color(UIColor.tertiarySystemBackground)).frame(height: DS.Size.s60)
                        .padding(.horizontal, DS.Space.l).padding(.bottom, DS.Space.m)
                        .shimmering().transition(.opacity)
                }

                if let spotlight = architectSpotlight {
                    HStack(spacing: DS.Space.s) {
                        Image(systemName: "pencil.and.ruler.fill").font(.caption).foregroundColor(brandColor)
                            .accessibilityHidden(true)
                        Text(spotlight).font(.caption).foregroundColor(.secondary)
                    }
                    .padding(.horizontal, DS.Space.l).padding(.bottom, DS.Space.m)
                    .transition(rowTransition)
                }

                TimelineBar(stops: stops, service: service, brandColor: brandColor)
                    .padding(.horizontal, DS.Space.l).padding(.bottom, DS.Space.m)
                    .transition(rowTransition)

                Divider().padding(.leading, (DS.Space.rowIndent + DS.Space.s))

                ForEach(stops, id: \.id) { stop in
                    if let building = service.building(for: stop) {
                        ItineraryStopRow(
                            stop: stop,
                            building: building,
                            arrivalTime: service.formattedArrivalTime(offsetMins: stop.arrivalOffsetMins),
                            description: narrativeService.stopDescriptions[building.id],
                            isGenerating: narrativeService.isGenerating,
                            brandColor: brandColor,
                            isLast: stop.id == stops.last?.id
                        )
                        .transition(rowTransition)
                    }
                }

                LiveMealsRow(dayMeals: dayMeals, isLoading: mealService.isLoading, brandColor: brandColor)
                    .transition(rowTransition)
            }
        }

        if !isLast { Divider() }
    }
}

// MARK: - Stop Row (iOS 26+)

@available(iOS 26.0, *)
struct ItineraryStopRow: View {
    let stop: PlannedStop
    let building: Building
    let arrivalTime: String
    let description: String?
    let isGenerating: Bool
    let brandColor: Color
    let isLast: Bool

    /// The directions button grows with the text size
    @ScaledMetric(relativeTo: .title3) private var directionsIconSize: CGFloat = 22

    var mapsURL: URL? {
        guard let lat = building.latitude, let lon = building.longitude else { return nil }
        let encoded = building.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "maps://?daddr=\(lat),\(lon)&q=\(encoded)&dirflg=w")
    }

    var body: some View {
        VStack(spacing: DS.Space.none) {
            HStack(alignment: .top, spacing: DS.Space.l) {
                // Time column: fixedSize keeps "10:15 AM" on one line, and the
                // min width lines the rows up while still growing with Dynamic Type
                VStack(alignment: .leading, spacing: DS.Space.xxs) {
                    Text(arrivalTime)
                        .font(.caption).fontWeight(.semibold).foregroundColor(brandColor)
                        .lineLimit(1).fixedSize()
                    Text("\(stop.visitDurationMins)m")
                        .font(.caption2).foregroundColor(.secondary)
                        .lineLimit(1).fixedSize()
                }
                .frame(minWidth: DS.Size.s60, alignment: .leading)
                // "Arrive 10:15 AM, stay 45 minutes" rather than "45 m" (read as metres)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Arrive \(arrivalTime), stay \(stop.visitDurationMins) minutes"))
                .padding(.top, DS.Space.xxs)

                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text(building.displayName).font(.subheadline).fontWeight(.semibold).foregroundColor(.primary)
                    if let desc = description {
                        Text(desc).font(.caption).foregroundColor(.secondary)
                    } else if isGenerating {
                        RoundedRectangle(cornerRadius: DS.Radius.compact)
                            .fill(Color.secondary.opacity(DS.Opacity.o10)).frame(height: DS.Size.s12).frame(maxWidth: DS.Size.s200).shimmering()
                    }
                    if stop.travelMinsFromPrev > 0 {
                        Label(
                            stop.requiresTransit ? "\(stop.travelMinsFromPrev) min · transit recommended" : "\(stop.travelMinsFromPrev) min walk",
                            systemImage: stop.requiresTransit ? "tram.fill" : "figure.walk"
                        )
                        .font(.caption2)
                        .foregroundColor(stop.requiresTransit ? .orange : .secondary)
                        .padding(.top, DS.Space.xxs)
                    }
                }
                // Name, description and walk time read as one stop
                .accessibilityElement(children: .combine)

                Spacer()

                if let url = mapsURL {
                    Link(destination: url) {
                        Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
                            .font(.system(size: directionsIconSize))
                            .foregroundColor(brandColor.opacity(DS.Opacity.o70))
                    }
                    .padding(.top, DS.Space.xxs)
                    .accessibilityLabel(Text("Walking directions to \(building.displayName)"))
                }
            }
            .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.m)

            if !isLast { Divider().padding(.leading, (DS.Space.rowIndent + DS.Space.gutter + DS.Space.xxs)) }
        }
    }
}
