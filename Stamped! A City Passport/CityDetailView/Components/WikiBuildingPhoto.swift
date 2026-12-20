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
    /// The decoded photo, from `LandmarkPhotoCache` (memory) or the network
    @State private var image: UIImage? = nil
    @State private var imageFailed = false

    @ScaledMetric(relativeTo: .largeTitle) private var fallbackIconSize: CGFloat = 44

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
                    .clipped()
                    .accessibilityLabel(accessibilityLabelText ?? String(localized: "Photo of \(building.displayName)"))
            } else if photoURL != nil {
                // Downloading; a failed download shows the same fallback as no photo
                if imageFailed { assetFallback } else { shimmerPlaceholder }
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
            let url = OfflineStore.shared.displayURL(for: summary.photoURL)
            // Already in memory (opened before, or prefetched by the city page): no shimmer at all
            if let url, let cached = LandmarkPhotoCache.shared.image(for: url) {
                image = cached
            }
            photoURL = url
            loaded = true
            guard let url, image == nil else { return }
            if let fetched = await LandmarkPhotoCache.shared.load(url) {
                image = fetched
            } else if !Task.isCancelled {
                imageFailed = true
            }
        }
    }

    // Shown when Wikipedia has no photo and no asset exists in the catalog
    private var assetFallback: some View {
        // The app's one missing-photo look (DSPlaceholder colors): brand tint and a building
        VStack(spacing: DS.Space.s) {
            Image(systemName: "building.columns")
                // Small thumbnails (like the Chronology strip) get a smaller icon and no caption
                .font(.system(size: min(fallbackIconSize, height * 0.4), weight: .semibold))
                .foregroundStyle(DS.Palette.accent.opacity(DS.Opacity.o80))
            if height >= 100 {
                Text("No photo available")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(DS.Palette.accent.opacity(DS.Opacity.o12))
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
                    .frame(height: DS.Size.s90)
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

// MARK: - Photo cache

/// Landmark photos kept in memory once decoded, so going back to a landmark (or opening one the
/// city page prefetched) shows its photo at once. `AsyncImage` keeps nothing: it downloaded and
/// decoded the photo again every time. Decoding runs off the main thread.
nonisolated final class LandmarkPhotoCache: @unchecked Sendable {
    static let shared = LandmarkPhotoCache()

    private let cache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 80 * 1024 * 1024   // decoded bytes, about 20 hero photos
        return cache
    }()

    func image(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    /// Downloads (through the shared URL cache) and decodes the photo, then keeps it.
    /// Nil when the download or decoding fails.
    @concurrent func load(_ url: URL) async -> UIImage? {
        if let cached = image(for: url) { return cached }
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let decoded = UIImage(data: data) else { return nil }
        #if canImport(UIKit)
        // Decode now, here, rather than on the main thread when it's first drawn
        let image = await decoded.byPreparingForDisplay() ?? decoded
        let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        #else
        let image = decoded
        let cost = Int(image.size.width * image.size.height * 4)
        #endif
        cache.setObject(image, forKey: url as NSURL, cost: cost)
        return image
    }
}

/// Gets a city's landmark pages ready while the city page is open: each landmark's Wikipedia
/// summary (hero photo and description) and its photo, one at a time at low priority, so a
/// tapped landmark opens with its photo and text already there.
enum LandmarkPrefetch {
    static func warm(_ buildings: [Building]) async {
        // Let the city page's own loads go first
        try? await Task.sleep(for: .seconds(1.5))
        // The architect links on a landmark page need this index; building it here keeps
        // it off the first landmark tap
        ArchitectIndex.warmUp()
        for building in buildings {
            guard !Task.isCancelled else { return }
            let summary = await WikimediaService.shared.summary(for: building.name, buildingID: building.id)
            if let url = OfflineStore.shared.displayURL(for: summary.photoURL) {
                _ = await LandmarkPhotoCache.shared.load(url)
            }
        }
    }
}
