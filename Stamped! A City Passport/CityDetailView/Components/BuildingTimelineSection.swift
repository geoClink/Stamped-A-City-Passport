//
//  BuildingTimelineSection.swift
//  Stamped! A City Passport
//
//  Horizontal chronological strip of buildings ordered by year built.
//  Each card shows the building's photo (black-and-white until stamped) and opens its page.
//

import SwiftUI

struct BuildingTimelineSection: View {
    /// The city page's view model, which each card's building page needs.
    let viewModel: CityDetailViewModel
    let buildings: [Building]
    let visitedIDs: Set<String>
    let isHighContrast: Bool

    // Places with no build year (lakes, mountains) can't go on a timeline.
    private var sorted: [Building] {
        buildings
            .filter(\.hasKnownYear)
            .sorted { $0.yearBuilt < $1.yearBuilt }
    }

    @ScaledMetric(relativeTo: .caption2) private var photoHeight: CGFloat = 64

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.m) {
            DSSectionHeader("Chronology", systemImage: "clock.arrow.circlepath", isHighContrast: isHighContrast)
                .dsPageMargin()

            ScrollView(.horizontal, showsIndicators: false) {
                // Lazy, so photos load as the strip scrolls instead of all at once
                LazyHStack(alignment: .top, spacing: DS.Space.none) {
                    ForEach(Array(sorted.enumerated()), id: \.element.id) { index, building in
                        let isVisited = visitedIDs.contains(building.id)
                        let isLast = index == sorted.count - 1

                        // Top-aligned so the connector's top padding lands it on the dots
                        HStack(alignment: .top, spacing: DS.Space.none) {
                            NavigationLink(destination: BuildingDetailView(building: building, viewModel: viewModel)) {
                                TimelineCell(building: building, isVisited: isVisited, isHighContrast: isHighContrast)
                            }
                            .buttonStyle(.plain)

                            if !isLast {
                                Rectangle()
                                    .fill(isHighContrast ? Color.primary.opacity(DS.Opacity.o40) : Color.secondary.opacity(DS.Opacity.o25))
                                    .frame(width: DS.Size.s20, height: DS.Size.s1)
                                    // Line up the connector with the dot under the photo and year
                                    .padding(.top, photoHeight + (DS.Space.hero + DS.Space.xsPlus))
                            }
                        }
                    }
                }
                .padding(DS.Space.l)
            }
            // The strip scrolls edge to edge inside the card
            .dsCard(padding: 0, isHighContrast: isHighContrast)
            .dsPageMargin()
        }
    }
}

// MARK: - Individual cell

private struct TimelineCell: View {
    let building: Building
    let isVisited: Bool
    let isHighContrast: Bool

    private var accent: Color { isHighContrast ? .primary : DS.Palette.accent }

    /// Fixed so the strip lines up, but scaled so two-line names still fit at large text sizes
    @ScaledMetric(relativeTo: .caption2) private var cellWidth: CGFloat = 100
    @ScaledMetric(relativeTo: .caption2) private var photoHeight: CGFloat = 64

    var body: some View {
        VStack(spacing: DS.Space.s) {
            // Black-and-white until stamped, so the strip shows progress at a glance
            WikiBuildingPhoto(building: building, height: photoHeight)
                .grayscale(isVisited ? 0 : 1)
                .clipShape(RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous))
                .accessibilityHidden(true)

            Text(String(building.yearBuilt))
                .font(.system(.caption2, design: .monospaced))
                .fontWeight(.bold)
                .foregroundColor(isVisited ? accent : .secondary)

            Circle()
                .fill(isVisited ? accent : Color.secondary.opacity(DS.Opacity.o30))
                .frame(width: DS.Size.s10, height: DS.Size.s10)
                .overlay(
                    Circle().stroke(isVisited ? accent : Color.clear, lineWidth: 1.5)
                        .scaleEffect(1.8)
                        .opacity(DS.Opacity.o30)
                )

            Text(building.displayName)
                .font(.caption2)
                .fontWeight(isVisited ? .semibold : .regular)
                .foregroundColor(isVisited ? .primary : .secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .frame(width: cellWidth - DS.Space.m)
        }
        .frame(width: cellWidth)
        .padding(.vertical, DS.Space.m)
        .padding(.horizontal, DS.Space.xs)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                .fill(isVisited
                    ? (isHighContrast ? Color.primary.opacity(DS.Opacity.o8) : DS.Palette.accent.opacity(DS.Opacity.o7))
                    : DS.Palette.insetFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous)
                .stroke(isVisited ? accent.opacity(DS.Opacity.o30) : Color.clear, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        // Two whole phrases, so "stamped" and "not yet visited" get translated too
        .accessibilityLabel(isVisited
            ? Text("\(String(building.yearBuilt)), \(building.displayName), stamped")
            : Text("\(String(building.yearBuilt)), \(building.displayName), not yet visited"))
        .accessibilityHint("Opens the building")
    }
}
