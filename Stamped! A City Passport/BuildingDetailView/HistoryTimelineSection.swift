//
//  HistoryTimelineSection.swift
//  Stamped! A City Passport
//
//  "Timeline" on a landmark's page (iPhone building page and the Vision Pro landmark
//  window): its dated moments from Wikidata, then "What the Papers Said", newspaper
//  pages from the year it was built (HistoryTimelineService).
//
//  Shows nothing while the timeline loads or when there is none. The newspapers load
//  on their own afterwards, since that search is slow.
//

import SwiftUI

struct HistoryTimelineSection: View {
    let building: Building
    let cityName: String
    var isHighContrast = false

    @State private var events: [HistoryEvent] = []
    @State private var clippings: [NewspaperClipping] = []
    @State private var searchingPapers = false
    /// National Register and UNESCO World Heritage listings
    @State private var heritage = Heritage()
    @State private var showsAllEvents = false

    private static let collapsedCount = 3
    private var shownEvents: [HistoryEvent] {
        showsAllEvents ? events : Array(events.prefix(Self.collapsedCount))
    }

    var body: some View {
        Group {
            if !events.isEmpty || !heritage.isEmpty {
                section
            } else {
                // Nothing to show yet: a zero-height view just to run the lookup
                Color.clear.frame(height: 0)
            }
        }
        .task(id: building.id) { await load() }
    }

    private func load() async {
        events = []
        clippings = []
        heritage = Heritage()
        let service = HistoryTimelineService.shared
        events = await service.timeline(for: building)
        heritage = await HeritageService.shared.heritage(for: building)
        guard !events.isEmpty, building.hasKnownYear,
              HistoryTimelineService.newspaperYears.contains(building.yearBuilt) else { return }
        searchingPapers = true
        clippings = await service.clippings(for: building, cityName: cityName)
        searchingPapers = false
    }

    private var section: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("Timeline", systemImage: "clock.arrow.circlepath", isHighContrast: isHighContrast)

            // Listings and dated events read as one placard
            VStack(alignment: .leading, spacing: DS.Space.l) {
                if !heritage.isEmpty {
                    HeritageBadges(heritage: heritage, isHighContrast: isHighContrast)
                }
                if !events.isEmpty {
                    VStack(alignment: .leading, spacing: DS.Space.none) {
                        ForEach(shownEvents) { event in
                            TimelineRow(event: event, isLast: event.id == shownEvents.last?.id, isHighContrast: isHighContrast)
                        }
                    }
                    // Long timelines open at three moments; the rest behind one tap
                    if events.count > Self.collapsedCount {
                        Button {
                            withAnimation(DS.Motion.quick) { showsAllEvents.toggle() }
                        } label: {
                            Text(showsAllEvents ? "Show less" : "Show all (\(events.count))")
                                .frame(minHeight: DS.Size.tapTarget, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                        .buttonStyle(.plain)
                    }
                }
            }
            .dsCard(isHighContrast: isHighContrast)

            if searchingPapers {
                DSLoadingRow(text: "Searching old newspapers…")
            } else if !clippings.isEmpty {
                papersSection
            }

            Text(clippings.isEmpty
                 ? "Dates from Wikidata"
                 : "Dates from Wikidata · Newspapers from the Library of Congress, Chronicling America")
                .font(.caption2)
                .foregroundStyle(isHighContrast ? .primary : .secondary)
        }
        .animation(DS.Motion.quick, value: clippings)
    }

    private var papersSection: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            Label("What the Papers Said", systemImage: "newspaper")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(clippings) { clipping in
                ClippingCard(clipping: clipping, isHighContrast: isHighContrast)
            }
            // The quotes are machine-read from century-old scans
            Text("Quotes are read automatically from old scans and may contain errors.")
                .font(.caption2)
                .foregroundStyle(isHighContrast ? .primary : .secondary)
        }
    }
}

// MARK: - Timeline row

private struct TimelineRow: View {
    let event: HistoryEvent
    let isLast: Bool
    var isHighContrast = false

    var body: some View {
        // Dot and line on the left, then the date over the event, so long dates
        // ("Dec 24, 1895") never wrap in a narrow column
        HStack(alignment: .top, spacing: DS.Space.m) {
            // The dot and the line down to the next one
            VStack(spacing: DS.Space.none) {
                Image(systemName: icon)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .frame(width: DS.Size.s24, height: DS.Size.s24)
                    .background(isHighContrast ? Color.primary : DS.Palette.accent, in: Circle())
                if !isLast {
                    Rectangle()
                        .fill(Color.secondary.opacity(DS.Opacity.o40))
                        .frame(width: DS.Size.s2)
                        .frame(minHeight: DS.Size.s20)
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(dateText)
                    .font(DS.Typography.data)
                    .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                Text(title)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, DS.Space.xxs)
            .padding(.bottom, isLast ? DS.Space.none : DS.Space.l)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        let label = event.label ?? ""
        switch event.kind {
        case .built: return String(localized: "Built", comment: "Timeline: the year a landmark was built")
        case .opened: return String(localized: "Opened", comment: "Timeline: the date a landmark opened")
        // Wikidata's P576 is "dissolved, abolished or demolished". For the standing landmarks in the
        // app it is almost always a closure (Michigan Central: closed 1988, reopened 2024), so say "Closed".
        case .demolished: return String(localized: "timeline.closed", defaultValue: "Closed", comment: "Timeline: the date a landmark closed (Wikidata's dissolved, abolished or demolished date)")
        case .event: return label
        case .heritage: return String(localized: "Listed: \(label)", comment: "Timeline: a heritage listing, e.g. \"Listed: National Historic Landmark\"")
        case .replaces: return String(localized: "Replaced \(label)", comment: "Timeline: the building that stood here before")
        case .replacedBy: return String(localized: "Replaced by \(label)", comment: "Timeline: the building that took its place")
        }
    }

    private var icon: String {
        switch event.kind {
        case .built: "hammer.fill"
        case .opened: "door.left.hand.open"
        case .demolished: "door.left.hand.closed"
        case .event: "star.fill"
        case .heritage: "seal.fill"
        case .replaces, .replacedBy: "arrow.triangle.swap"
        }
    }

    /// As exact as Wikidata knows it: "Jun 29, 1989", "June 1989", "1929", "1920s" or "c. 1500"
    private var dateText: String {
        // Wikidata dates are midnight UTC; in local time they could show the day before
        let utc = TimeZone(identifier: "UTC")!
        if event.year < 1 {
            return String(localized: "\(String(1 - event.year)) BC", comment: "Timeline: a year before the common era")
        }
        if let date = event.date, event.precision >= 11 {
            return date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: utc))
        }
        if let date = event.date, event.precision == 10 {
            return date.formatted(Date.FormatStyle(timeZone: utc).month(.abbreviated).year())
        }
        let year = String(event.year)
        if event.precision == 8 { return String(localized: "\(year)s", comment: "Timeline: a decade, e.g. \"1920s\"") }
        if event.precision < 8 { return String(localized: "c. \(year)", comment: "Timeline: an approximate year") }
        return year
    }
}

// MARK: - Newspaper clipping

private struct ClippingCard: View {
    let clipping: NewspaperClipping
    var isHighContrast = false

    @ScaledMetric(relativeTo: .subheadline) private var imageWidth: CGFloat = 72

    var body: some View {
        Link(destination: clipping.pageURL) {
            HStack(alignment: .top, spacing: DS.Space.m) {
                // The scanned front page, a hint of what opens
                AsyncImage(url: clipping.imageURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    DSPlaceholder(systemImage: "newspaper")
                }
                .frame(width: imageWidth, height: imageWidth * 1.3)
                .clipShape(RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous))
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text(clipping.paper)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text(clipping.date.formatted(Date.FormatStyle(date: .long, time: .omitted,
                                                                   timeZone: TimeZone(identifier: "UTC")!)))
                        .font(.caption)
                        .foregroundStyle(isHighContrast ? .primary : .secondary)
                    Text(clipping.quote)
                        .font(.callout.italic())
                        .foregroundStyle(.primary)
                        .lineLimit(5)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    Label("Read the page", systemImage: "arrow.up.right.square")
                        .font(.caption.bold())
                        .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Opens the newspaper page on loc.gov"))
    }
}

// MARK: - Listings

/// Why it matters: World Heritage and National Register listings, each linked to its record
private struct HeritageBadges: View {
    let heritage: Heritage
    var isHighContrast = false

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            if let site = heritage.unesco {
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Label {
                        if let year = site.yearInscribed {
                            Text("UNESCO World Heritage Site since \(String(year))")
                        } else {
                            Text("UNESCO World Heritage Site")
                        }
                    } icon: {
                        Image(systemName: "globe.europe.africa.fill")
                    }
                    .font(.subheadline.bold())
                    if !site.summary.isEmpty {
                        Text(verbatim: site.summary)
                            .font(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let url = site.url {
                        Link(destination: url) {
                            Text(verbatim: site.name).font(.caption)
                        }
                    }
                    Text("Text: UNESCO World Heritage Centre, CC BY-SA 3.0 IGO")
                        .font(.caption2)
                        .foregroundStyle(isHighContrast ? .primary : .secondary)
                }
            }
            if let url = heritage.nrhpURL {
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Label("Listed on the National Register of Historic Places", systemImage: "building.columns.fill")
                        .font(.subheadline.bold())
                    Link("See the official listing and nomination", destination: url)
                        .font(.caption)
                }
            }
        }
    }
}
