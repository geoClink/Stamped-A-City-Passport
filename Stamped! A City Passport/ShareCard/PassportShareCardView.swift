import SwiftUI

// MARK: - Share Sheet

struct PassportShareCardView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var progress = GlobalProgressManager.shared
    @StateObject private var cityVM = CityViewModel()

    @State private var renderedImage: Image?

    private var cities: [CityLocation.City] { cityVM.allCities }

    private var visitedCities: [CityLocation.City] {
        cities.filter { city in
            city.buildings.contains { progress.visitedIDs.contains($0.id) }
        }
    }

    private var countryCount: Int {
        Set(visitedCities.map { $0.country }).count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.Space.xl) {
                    cardPreview
                    shareButton
                }
                .padding(.vertical, DS.Space.xl)
            }
            .background(DS.Palette.pageBackground)
            .navigationTitle("Share Passport")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                AppToolbarItem(placement: .closeSheet) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(DS.Palette.accent)
                }
            }
        }
        .task { await renderCard() }
    }

    // MARK: - Card Preview

    private var cardPreview: some View {
        PassportCard(
            stampCount: progress.visitedIDs.count,
            cityCount: visitedCities.count,
            countryCount: countryCount,
            visitedCities: visitedCities
        )
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.large, style: .continuous))
        // Kept on purpose: the preview reads as a printed card you're about to hand over
        .shadow(color: .black.opacity(DS.Opacity.o30), radius: 20, x: 0, y: 8)
        .padding(.horizontal, DS.Space.xl)
        // One element for VoiceOver: the card's tiny printed labels read as a summary
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Passport card. Stamps: \(progress.visitedIDs.count). Cities: \(visitedCities.count). Countries: \(countryCount)."))
        .accessibilityAddTraits(.isImage)
    }

    // MARK: - Share Button

    /// The App Store link that goes with a shared passport (campaign "app-share")
    private static let appStoreShareLink = ShareCardLink.appStore(campaign: "app-share")

    /// Sent with the picture (in Messages, Mail and most apps), so friends can tap straight to the app
    private var shareMessage: String {
        String(format: NSLocalizedString("My Stamped! passport. Get the app: %@",
                                         comment: "Text sent with a shared passport picture; %@ is the App Store link"),
               Self.appStoreShareLink)
    }

    @ViewBuilder
    private var shareButton: some View {
        if let image = renderedImage {
            ShareLink(
                item: image,
                message: Text(shareMessage),
                preview: SharePreview("My Stamped! Passport", image: image)
            ) {
                Label("Share Passport", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DS.Space.l)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                            .fill(DS.Palette.accent)
                    )
                    .padding(.horizontal, DS.Space.xl)
            }
        } else {
            // The card's picture is still rendering: a skeleton where it will sit
            DSSkeletonBlock()
                .frame(maxWidth: .infinity, minHeight: DS.Size.s300)
                .padding(.horizontal, DS.Space.xl)
        }
    }

    // MARK: - Render

    @MainActor
    private func renderCard() async {
        let card = PassportCard(
            stampCount: progress.visitedIDs.count,
            cityCount: visitedCities.count,
            countryCount: countryCount,
            visitedCities: visitedCities
        )
        renderedImage = ShareCardRenderer.image(of: card)
    }
}

// MARK: - Passport Card Design

/// Rendered to a fixed 360x500 image, so its type uses fixed point sizes on purpose:
/// Dynamic Type would reflow the layout and push content off the card.

struct PassportCard: View {
    let stampCount: Int
    let cityCount: Int
    let countryCount: Int
    let visitedCities: [CityLocation.City]

    static let orange = DS.Palette.accent
    static let cardWidth: CGFloat = 360
    static let cardHeight: CGFloat = 500

    private var displayCities: [CityLocation.City] { Array(visitedCities.prefix(14)) }
    private var extraCount: Int { max(0, visitedCities.count - 14) }

    var body: some View {
        VStack(spacing: DS.Space.none) {
            topBand
            bottomSection
        }
        .frame(width: Self.cardWidth, height: Self.cardHeight)
        .background(Color.white)
        // A printed card at the standard text size, like CityStampShareCard: the
        // brand bar's .headline would otherwise grow off the fixed-size card
        .dynamicTypeSize(.large)
    }

    // MARK: - Orange top band

    private var topBand: some View {
        VStack(spacing: DS.Space.none) {
            ShareCardBrandBar()

            // Big stamp count
            VStack(spacing: DS.Space.s) {
                Text("\(stampCount)")
                    .font(.system(size: 88, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)

                Text("STAMPS COLLECTED")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(DS.Opacity.o85))
                    .tracking(3)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, DS.Space.xl)

            // Cities / countries row
            HStack(spacing: DS.Space.none) {
                statBlock(value: cityCount, label: "CITIES")
                Rectangle()
                    .fill(.white.opacity(DS.Opacity.o30))
                    .frame(width: DS.Size.s1, height: DS.Size.s28)
                statBlock(value: countryCount, label: "COUNTRIES")
            }
            .padding(.bottom, DS.Space.xl)
        }
        .background(Self.orange)
    }

    private func statBlock(value: Int, label: String) -> some View {
        VStack(spacing: DS.Space.xxs) {
            Text("\(value)")
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.white.opacity(DS.Opacity.o75))
                .tracking(2)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - White bottom section with city tags

    private var bottomSection: some View {
        VStack(alignment: .leading, spacing: DS.Space.s) {
            if !visitedCities.isEmpty {
                Text("CITIES VISITED")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Self.orange)
                    .tracking(3)
                    .padding(.top, DS.Space.l)
                    .padding(.horizontal, DS.Space.l)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 74, maximum: 120), spacing: DS.Space.s)],
                    spacing: DS.Space.s
                ) {
                    ForEach(displayCities) { city in
                        Text(city.displayName)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Self.orange)
                            .padding(.horizontal, DS.Space.s)
                            .padding(.vertical, DS.Space.xs)
                            .background(Self.orange.opacity(DS.Opacity.o10), in: RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous))
                            .lineLimit(1)
                    }
                    if extraCount > 0 {
                        Text("+\(extraCount) more")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Self.orange.opacity(DS.Opacity.o60))
                            .padding(.horizontal, DS.Space.s)
                            .padding(.vertical, DS.Space.xs)
                            .background(Self.orange.opacity(DS.Opacity.o5), in: RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous))
                    }
                }
                .padding(.horizontal, DS.Space.l)
            }

            Spacer(minLength: 0)

            ShareCardFooter()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
