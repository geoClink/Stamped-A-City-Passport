//
//  ThenNowShareCard.swift
//  Stamped! A City Passport
//
//  Then & Now as a picture to share: a landmark's bundled archive photo beside today's
//  Wikipedia photo, with its name, city and years. Every photo keeps its credit and licence
//  line on the card (the archives and Commons ask for it). Today's photo is left out when its
//  licence can't be read or it isn't free, so the card never shows a photo without its credit.
//

import SwiftUI

// MARK: - Button

/// "Share Then & Now" on a landmark with a bundled historic photo; opens the card in a sheet.
struct ThenNowShareButton: View {
    let building: Building
    let cityName: String
    var isHighContrast = false
    /// Just the share icon, for a section header
    var iconOnly = false

    @State private var showingCard = false

    var body: some View {
        if CampusArchivePhotos.hasPhotos(forBuildingID: building.id) {
            Button {
                showingCard = true
            } label: {
                if iconOnly {
                    Label("Share Then & Now", systemImage: "square.and.arrow.up")
                        .labelStyle(.iconOnly)
                        .font(.body.weight(.semibold))
                        // 44 pt, Apple's smallest comfortable tap target
                        .frame(minWidth: DS.Size.tapTarget, minHeight: DS.Size.tapTarget)
                        .contentShape(Rectangle())
                        .padding(.vertical, -DS.Space.m)
                } else {
                    Label("Share Then & Now", systemImage: "square.and.arrow.up")
                        .font(.subheadline.bold())
                }
            }
            .accessibilityLabel(Text("Share Then & Now"))
            .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
            .accessibilityHint(Text("Makes a picture of the old photo beside today's to share"))
            .sheet(isPresented: $showingCard) {
                ThenNowShareSheet(building: building, cityName: cityName)
                    .dsPhotoSheet()
            }
        }
    }
}

// MARK: - Sheet

/// Loads both photos, draws the card and offers it to share.
struct ThenNowShareSheet: View {
    let building: Building
    let cityName: String

    @Environment(\.dismiss) private var dismiss
    @State private var image: Image?
    @State private var failed = false
    /// Share was tapped: closing the sheet afterwards is a happy moment for the rating prompt
    @State private var shared = false

    private var shareMessage: String {
        String(format: NSLocalizedString("Then & Now: %1$@, %2$@, on Stamped! Get the app: %3$@",
                                         comment: "Text sent with a shared Then & Now picture; %1$@ is the landmark, %2$@ the city, %3$@ the App Store link"),
               building.displayName, cityName, ShareCardLink.appStore(campaign: "thennow-share"))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.Space.l) {
                    if let image {
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: ThenNowCard.cardWidth)
                            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
                            .shadow(color: .black.opacity(DS.Opacity.o15), radius: 8, y: 4)
                            .accessibilityLabel(Text("Then and now picture of \(building.displayName)"))
                        ShareLink(item: image, message: Text(shareMessage),
                                  preview: SharePreview(building.displayName, image: image)) {
                            Label("Share", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: ThenNowCard.cardWidth)
                                .padding(.vertical, DS.Space.m)
                                .background(DS.Palette.accent, in: RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .simultaneousGesture(TapGesture().onEnded { shared = true })
                    } else if failed {
                        Label("Image unavailable", systemImage: "photo")
                            .foregroundStyle(.secondary)
                            // Same height as the loading spinner, so the sheet doesn't jump when it fails
                            .frame(maxWidth: .infinity, minHeight: DS.Size.s300)
                    } else {
                        DSSkeletonBlock()
                            .frame(maxWidth: .infinity, minHeight: DS.Size.s300)
                    }
                }
                .padding(DS.Space.page)
                .frame(maxWidth: .infinity)
            }
            .background(DS.Palette.pageBackground)
            .navigationTitle(Text("Then & Now"))
            #if !os(macOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                AppToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .task(id: building.id) { await render() }
        .onDisappear {
            if shared { GlobalProgressManager.shared.noteHappyMoment(.sharedThenNow) }
        }
        #if os(macOS)
        .frame(minWidth: DS.Size.s460, idealWidth: DS.Size.s480, minHeight: DS.Size.s640)
        #endif
    }

    private func render() async {
        guard let then = CampusArchivePhotos.photos(forBuildingID: building.id).first,
              let thenImage = UIImage(contentsOfFile: then.largeURL.path) else {
            failed = true
            GlobalProgressManager.shared.noteProblem()
            return
        }
        let today = await ThenNowToday.load(for: building)
        guard !Task.isCancelled else { return }
        let card = ThenNowCard(building: building, cityName: cityName,
                               thenImage: thenImage, thenCaption: then.caption, thenCredit: then.credit,
                               todayImage: today?.image, todayCredit: today?.credit)
        image = ShareCardRenderer.image(of: card, scale: 3)
        failed = image == nil
    }
}

// MARK: - Today's photo

/// Today's Wikipedia photo of a landmark with its Commons author and licence.
enum ThenNowToday {
    struct Photo {
        let image: UIImage
        /// "Ziko · CC BY-SA 4.0 · Wikimedia Commons"
        let credit: String
    }

    static func load(for building: Building) async -> Photo? {
        let summary = await WikimediaService.shared.summary(for: building.name, buildingID: building.id)
        guard let original = summary.photoURL,
              let credit = await commonsCredit(for: original),
              let url = OfflineStore.shared.displayURL(for: original),
              let image = await LandmarkPhotoCache.shared.load(url) else { return nil }
        return Photo(image: image, credit: credit)
    }

    /// The file page a Wikimedia upload URL belongs to, and the wiki that holds it.
    /// ".../wikipedia/commons/thumb/a/ab/Name.jpg/960px-Name.jpg" → ("commons.wikimedia.org", "Name.jpg").
    /// Wikipedia serves its photos from upload.wikimedia.org and, lately, thumb.wikimedia.org.
    static func fileTitle(for url: URL) -> (host: String, name: String)? {
        guard ["upload.wikimedia.org", "thumb.wikimedia.org"].contains(url.host ?? "") else { return nil }
        let parts = url.pathComponents   // ["/", "wikipedia", "commons", "thumb", "a", "ab", "Name.jpg", ...]
        guard parts.count >= 6, parts[1] == "wikipedia" else { return nil }
        let repository = parts[2]
        let nameIndex = parts[3] == "thumb" ? 6 : 5
        guard parts.indices.contains(nameIndex) else { return nil }
        let host = repository == "commons" ? "commons.wikimedia.org" : "\(repository).wikipedia.org"
        return (host, parts[nameIndex])
    }

    /// "Author · Licence · Wikimedia Commons", or nil for a non-free file or one with no licence.
    static func commonsCredit(for url: URL) async -> String? {
        guard let file = fileTitle(for: url) else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = file.host
        components.path = "/w/api.php"
        components.queryItems = [
            "action": "query", "format": "json", "formatversion": "2", "prop": "imageinfo",
            "iiprop": "extmetadata", "iiextmetadatafilter": "Artist|LicenseShortName|NonFree",
            "titles": "File:\(file.name)",
        ].map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let requestURL = components.url else { return nil }
        var request = URLRequest(url: requestURL)
        // Wikimedia asks apps to identify themselves
        request.setValue("Stamped-A-City-Passport/2.3 (iOS)", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let response = try? JSONDecoder().decode(MetadataResponse.self, from: data),
              let metadata = response.query?.pages.first?.imageinfo?.first?.extmetadata
        else { return nil }
        return credit(from: metadata)
    }

    static func credit(from metadata: [String: MetadataResponse.Value]) -> String? {
        guard metadata["NonFree"]?.value != "true",
              let license = metadata["LicenseShortName"]?.value?.trimmingCharacters(in: .whitespaces),
              !license.isEmpty else { return nil }
        let artist = plainText(metadata["Artist"]?.value ?? "")
        let author = artist.isEmpty ? nil : String(artist.prefix(60))
        return [author, license, "Wikimedia Commons"].compactMap { $0 }.joined(separator: " · ")
    }

    /// "<a href=\"…\">Ziko</a>" → "Ziko"
    private static func plainText(_ html: String) -> String {
        var text = html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        for (entity, character) in ["&amp;": "&", "&quot;": "\"", "&#039;": "'", "&#39;": "'", "&nbsp;": " ", "&lt;": "<", "&gt;": ">"] {
            text = text.replacingOccurrences(of: entity, with: character)
        }
        return text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    }

    struct MetadataResponse: Decodable {
        let query: Query?
        struct Query: Decodable { let pages: [Page] }
        struct Page: Decodable { let imageinfo: [Info]? }
        struct Info: Decodable { let extmetadata: [String: Value]? }
        struct Value: Decodable {
            let value: String?
            init(value: String?) { self.value = value }
            // A few values are numbers rather than text; treat those as missing
            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                value = try? container.decode(String.self, forKey: .value)
            }
            private enum CodingKeys: String, CodingKey { case value }
        }
    }
}

// MARK: - Card

/// Rendered to a fixed-size picture, so its type uses fixed point sizes on purpose
/// (as the passport card does): Dynamic Type would push content off the card.
struct ThenNowCard: View {
    let building: Building
    let cityName: String
    let thenImage: UIImage
    let thenCaption: String?
    let thenCredit: String
    var todayImage: UIImage?
    var todayCredit: String?

    static let cardWidth: CGFloat = 360
    private static let photoHeight: CGFloat = 220

    /// "ca. 1920" or "1912" from the archive's caption
    static func year(in caption: String?) -> String? {
        guard let caption,
              let range = caption.range(of: #"(ca\. )?\b1[5-9]\d\d\b"#, options: .regularExpression) else { return nil }
        return String(caption[range])
    }

    private var thenLabel: String {
        let then = NSLocalizedString("Then", comment: "Then & Now share picture: label on the old photo")
        return Self.year(in: thenCaption).map { "\(then) · \($0)" } ?? then
    }

    private var nowLabel: String {
        let now = NSLocalizedString("Now", comment: "Then & Now share picture: label on today's photo")
        return "\(now) · \(Calendar.current.component(.year, from: Date()))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.none) {
            ShareCardBrandBar()
                .background(DS.Palette.accent)

            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(verbatim: building.displayName)
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(.black)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(verbatim: yearsLine)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.black.opacity(DS.Opacity.o60))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, DS.Space.l)
            .padding(.top, DS.Space.l)
            .padding(.bottom, DS.Space.m)

            HStack(spacing: DS.Space.xs) {
                photo(thenImage, label: thenLabel)
                if let todayImage {
                    photo(todayImage, label: nowLabel)
                }
            }
            .frame(height: Self.photoHeight)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.small, style: .continuous))
            .padding(.horizontal, DS.Space.l)

            // Each photo's credit and licence, as its archive or Commons asks
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                creditLine(NSLocalizedString("Then", comment: "Then & Now share picture: label on the old photo"), thenCredit)
                if todayImage != nil, let todayCredit {
                    creditLine(NSLocalizedString("Now", comment: "Then & Now share picture: label on today's photo"), todayCredit)
                }
            }
            .padding(.horizontal, DS.Space.l)
            .padding(.top, DS.Space.s)
            .padding(.bottom, DS.Space.m)

            ShareCardFooter()
        }
        .frame(width: Self.cardWidth)
        .background(Color.white)
        // A printed card: always light, at the standard text size, whatever the phone is set to
        .environment(\.colorScheme, .light)
        .dynamicTypeSize(.large)
    }

    /// "Detroit · Built 1928"
    private var yearsLine: String {
        guard building.hasKnownYear else { return cityName }
        let built = String(format: NSLocalizedString("Built %d", comment: "Then & Now share picture: the year a landmark was built"),
                           building.yearBuilt)
        return "\(cityName) · \(built)"
    }

    private func photo(_ image: UIImage, label: String) -> some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay(alignment: .bottomLeading) {
                Text(verbatim: label.uppercased())
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, DS.Space.s)
                    .padding(.vertical, DS.Space.xs)
                    .background(.black.opacity(DS.Opacity.o60), in: Capsule())
                    .padding(DS.Space.s)
            }
    }

    private func creditLine(_ label: String, _ credit: String) -> some View {
        Text(verbatim: "\(label): \(credit)")
            .font(.system(size: 8))
            .foregroundStyle(.black.opacity(DS.Opacity.o55))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }
}
