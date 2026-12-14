//
//  WikiBuildingPhoto.swift
//  Stamped! A City Passport
//
//  Shows the Wikipedia CC-licensed photo for a building.
//  Falls back to the asset catalog image if Wikipedia has nothing.
//

import SwiftUI

struct WikiBuildingPhoto: View {
    let building: Building
    let height: CGFloat
    var contentMode: ContentMode = .fill  // .fit shows full image; .fill crops to fill frame
    /// Replaces "Photo of <name>" for VoiceOver. The quiz uses this so the label
    /// doesn't give away the answer.
    var accessibilityLabelText: String? = nil
    /// Called when there's no photo to show (none on Wikipedia, or it failed to load)
    var onUnavailable: (() -> Void)? = nil

    @State private var photoURL: URL? = nil
    @State private var loaded = false

    @ScaledMetric(relativeTo: .largeTitle) private var fallbackIconSize: CGFloat = 44

    var body: some View {
        ZStack {
            if let url = photoURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: height)
                            .clipped()
                            .accessibilityLabel(accessibilityLabelText ?? String(localized: "Photo of \(building.displayName)"))
                    case .failure:
                        assetFallback
                    case .empty:
                        shimmerPlaceholder
                    @unknown default:
                        assetFallback
                    }
                }
                // Frame on AsyncImage itself prevents layout shift when image loads
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .clipped()
            } else if loaded {
                assetFallback
            } else {
                shimmerPlaceholder
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .task {
            let summary = await WikimediaService.shared.summary(for: building.name, buildingID: building.id)
            // A city saved for offline use loads its saved photo file instead
            photoURL = OfflineStore.shared.displayURL(for: summary.photoURL)
            loaded = true
        }
    }

    // Shown when Wikipedia has no photo and no asset exists in the catalog
    private var assetFallback: some View {
        // The app's one missing-photo look (DSPlaceholder colors): brand tint and a building
        VStack(spacing: DS.Space.s) {
            Image(systemName: "building.columns")
                // Small thumbnails (like the Chronology strip) get a smaller icon and no caption
                .font(.system(size: min(fallbackIconSize, height * 0.4), weight: .semibold))
                .foregroundStyle(DS.Palette.accent.opacity(0.8))
            if height >= 100 {
                Text("No photo available")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(DS.Palette.accent.opacity(0.12))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText == nil ? String(localized: "No photo available for \(building.displayName)") : String(localized: "No photo available"))
        .onAppear { onUnavailable?() }
    }

    private var shimmerPlaceholder: some View {
        Rectangle()
            .fill(DS.Palette.cardBackground)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .shimmering()
    }
}

// MARK: - Wikipedia description card

struct WikiDescriptionCard: View {
    let building: Building
    var isHighContrast = false

    @State private var extract: String? = nil
    @State private var isLoading = true
    @State private var expanded = false

    var body: some View {
        Group {
            if isLoading {
                // Reserve space so the layout doesn't shift when content loads
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .fill(DS.Palette.cardBackground)
                    .frame(height: 90)
                    .shimmering()
            } else if let text = extract {
                VStack(alignment: .leading, spacing: DS.Space.s) {
                    HStack(spacing: DS.Space.xs) {
                        Image(systemName: "w.circle.fill")
                            .font(.caption)
                            .accessibilityHidden(true)
                        Text("From Wikipedia")
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundColor(isHighContrast ? .primary : .secondary)
                    Text(text)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                        .lineLimit(expanded ? nil : 4)
                        .fixedSize(horizontal: false, vertical: true)
                    if !expanded {
                        Button("Read more") { withAnimation(DS.Motion.quick) { expanded = true } }
                            .font(.caption.bold())
                            .foregroundColor(isHighContrast ? .primary : DS.Palette.accent)
                            .accessibilityLabel("Read more about \(building.displayName)")
                            .accessibilityHint("Expands the full Wikipedia description")
                    }
                }
                .dsCard(isHighContrast: isHighContrast)
                .transition(.opacity)
            }
            // If loaded and no extract: render nothing (no reserved space needed)
        }
        .animation(DS.Motion.fadeIn, value: isLoading)
        .task {
            let summary = await WikimediaService.shared.summary(for: building.name, buildingID: building.id)
            // The same article in the reader's language when there is one, else the English
            if summary.extract != nil, let title = summary.articleTitle,
               let local = await WikimediaService.shared.localizedExtract(englishTitle: title) {
                extract = local
            } else {
                extract = summary.extract
            }
            isLoading = false
        }
    }
}
