//
//  WikimediaService.swift
//  Stamped! A City Passport
//
//  Fetches the main CC-licensed photo and opening paragraph for any building
//  using the Wikipedia REST API. No API key required.
//
//  Falls back gracefully: if Wikipedia has no article, the UI falls back to
//  the app's asset catalog image.
//

import Foundation

// MARK: - Result model

struct WikiSummary {
    let photoURL: URL?
    let extract: String?     // First paragraph from Wikipedia article
    /// The article the photo came from, so the photo gallery can look in the same one
    var articleTitle: String? = nil
}

// MARK: - Service

actor WikimediaService {
    static let shared = WikimediaService()

    // In-memory cache: building ID (or name, for lookups without one) → summary
    private var cache: [String: WikiSummary] = [:]
    /// Lookups under way. A landmark page asks twice at once (the photo and the Wikipedia
    /// card); the second waits for the first instead of repeating every request.
    private var inFlight: [String: Task<WikiSummary?, Never>] = [:]

    private init() {}

    /// Pass `buildingID` for landmarks: some names are shared between cities
    /// ("Union Station" is in Los Angeles and Portland), and the ID keeps them apart.
    func summary(for buildingName: String, buildingID: String? = nil) async -> WikiSummary {
        let cacheKey = buildingID ?? buildingName
        if let cached = cache[cacheKey] { return cached }

        // A city saved for offline use (OfflineStore): its saved copy, without the network
        if let saved = OfflineStore.shared.summary(forKey: cacheKey) {
            let result = WikiSummary(photoURL: saved.photoURL, extract: saved.extract, articleTitle: saved.articleTitle)
            cache[cacheKey] = result
            return result
        }

        // No connection or a cancelled load: no photo or text for now (the views show their
        // placeholders), and nothing is cached, so the next view of this landmark tries again
        let lookup: Task<WikiSummary?, Never>
        if let running = inFlight[cacheKey] {
            lookup = running
        } else {
            lookup = Task { try? await self.lookUp(buildingName, buildingID: buildingID) }
            inFlight[cacheKey] = lookup
        }
        let result = await lookup.value
        inFlight[cacheKey] = nil
        // The shared lookup isn't cancelled when a page closes, so a result is complete
        guard let result else { return WikiSummary(photoURL: nil, extract: nil) }
        cache[cacheKey] = result
        return result
    }

    /// A fresh copy for "Save for Offline": skips both caches, and throws when the
    /// connection fails, so a dropped connection isn't saved as "no article".
    func summaryForSaving(for buildingName: String, buildingID: String? = nil) async throws -> WikiSummary {
        let result = try await lookUp(buildingName, buildingID: buildingID)
        cache[buildingID ?? buildingName] = result
        return result
    }

    // MARK: - The reader's language

    // "ja|Tokyo Tower" → that article's opening in Japanese (nil: no article in that language)
    private var localizedCache: [String: String?] = [:]

    /// The opening of the same article in the app's language, for the "From Wikipedia" card.
    /// nil in English, when that Wikipedia has no article on it, or offline: the card then
    /// shows the English opening. Everything else (photos, the timeline, campus history,
    /// saving for offline) keeps using the English article.
    func localizedExtract(englishTitle: String) async -> String? {
        guard let language = Self.wikipediaLanguage else { return nil }
        let key = "\(language.code)|\(englishTitle)"
        if let cached = localizedCache[key] { return cached }

        // Wikipedia's own link from the English article to the same article in another language
        var components = URLComponents(string: "https://en.wikipedia.org/w/api.php")!
        components.queryItems = [
            .init(name: "action", value: "query"), .init(name: "format", value: "json"),
            .init(name: "formatversion", value: "2"), .init(name: "redirects", value: "1"),
            .init(name: "prop", value: "langlinks"), .init(name: "lllang", value: language.code),
            .init(name: "titles", value: englishTitle),
        ]
        guard let linksURL = components.url,
              let (linksData, _) = try? await URLSession.shared.data(for: wikiRequest(linksURL)) else {
            return nil  // offline: not cached, so the next visit tries again
        }
        let links = try? JSONDecoder().decode(LangLinksResponse.self, from: linksData)
        guard let localTitle = links?.query?.pages?.first?.langlinks?.first?.title else {
            localizedCache[key] = .some(nil)
            return nil
        }

        guard let url = URL(string: "https://\(language.code).wikipedia.org/api/rest_v1/page/summary/\(encodedTitle(localTitle))") else {
            return nil
        }
        var request = wikiRequest(url)
        // Chinese Wikipedia serves either script; the app is in Simplified Chinese
        if let variant = language.variant { request.setValue(variant, forHTTPHeaderField: "Accept-Language") }
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let decoded = try? JSONDecoder().decode(WikiAPIResponse.self, from: data)
        let extract = decoded?.type == "disambiguation" ? nil : decoded?.extract.flatMap { $0.isEmpty ? nil : $0 }
        if !Task.isCancelled { localizedCache[key] = .some(extract) }
        return extract
    }

    /// The Wikipedia matching the language the app is shown in; nil for English
    nonisolated static var wikipediaLanguage: (code: String, variant: String?)? {
        let app = Bundle.main.preferredLocalizations.first ?? "en"
        if app.hasPrefix("en") { return nil }
        if app.hasPrefix("zh") { return ("zh", "zh-hans") }
        return (String(app.prefix { $0 != "-" && $0 != "_" }), nil)
    }

    /// The Wikipedia lookup itself. Throws only on a network error or a server that
    /// couldn't answer (URLError).
    private func lookUp(_ buildingName: String, buildingID: String?) async throws -> WikiSummary {
        // Wikipedia only has a different place with this name: show nothing rather than the wrong photo
        if let buildingID, Self.skipWikipedia.contains(buildingID) {
            return WikiSummary(photoURL: nil, extract: nil)
        }

        // No Wikipedia article, but Wikimedia Commons has a free photo of it
        if let buildingID, let photo = Self.commonsPhotos[buildingID] {
            return WikiSummary(photoURL: URL(string: photo), extract: nil)
        }

        // Try the most specific title first, then looser versions of the name
        let override = buildingID.flatMap { Self.titleOverrides[$0] ?? Self.campusTitleOverrides[$0] }
        var candidates = [override ?? buildingName]
        candidates.append(simplify(buildingName))
        candidates.append(simplify(removingParenthetical(buildingName)))

        var result = WikiSummary(photoURL: nil, extract: nil)
        var tried = Set<String>()
        for title in candidates where !tried.contains(title) {
            tried.insert(title)
            if let found = try await fetch(title: title) {
                result = found
                break
            }
        }
        return result
    }

    /// The opening of a city's Wikipedia article. Many city names ("New York",
    /// "Portland") lead to a "may refer to" list, so those use their full title.
    func citySummary(for cityName: String) async -> WikiSummary {
        await summary(for: Self.cityTitleOverrides[cityName] ?? cityName)
    }

    // MARK: - Private

    /// nil when there's no usable article; throws when the connection fails or the
    /// server can't answer right now (rate limited or down), which says nothing about the article
    private func fetch(title: String) async throws -> WikiSummary? {
        let encoded = encodedTitle(title)
        guard let url = URL(string: "https://en.wikipedia.org/api/rest_v1/page/summary/\(encoded)") else {
            return nil
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: wikiRequest(url))
            let status = (response as? HTTPURLResponse)?.statusCode
            if status == 429 || (status ?? 0) >= 500 { throw URLError(.badServerResponse) }
            guard status == 200 else { return nil }

            guard let decoded = try? JSONDecoder().decode(WikiAPIResponse.self, from: data) else { return nil }
            // A "may refer to" list of other articles, not the place itself: try the next title
            if decoded.type == "disambiguation" { return nil }

            // A phone-sized copy of the lead photo (see sizedPhotoURL)
            var photoURL = Self.sizedPhotoURL(original: decoded.originalimage, thumbnail: decoded.thumbnail)

            // Some articles have no lead photo, or use a logo/diagram as it
            // (e.g. One World Trade Center). Look further down the article instead.
            if photoURL == nil || isLogoOrDiagram(photoURL) {
                photoURL = await firstPhotoInArticle(encodedTitle: encoded) ?? photoURL
            }

            let extract = decoded.extract?.isEmpty == false ? decoded.extract : nil

            return WikiSummary(photoURL: photoURL, extract: extract, articleTitle: decoded.title)
        } catch let error as URLError {
            throw error
        } catch {
            return nil
        }
    }

    /// First real photograph (not a logo, map or diagram) in the article's media list.
    /// The width asked for: one of Wikimedia's standard thumbnail sizes, sharp on any iPhone or iPad
    nonisolated static let photoWidth = 1280

    /// The lead photo at `photoWidth` instead of the full original. Originals can be huge
    /// (Chicago's is 3,736 px and 8 MB), slow enough on a phone that the page showed
    /// "No photo available" while waiting. Wikimedia thumbnail URLs carry their width
    /// ("/330px-"), so the summary's thumbnail is re-sized to `photoWidth`. A photo that's
    /// already smaller than that, or a thumbnail without a width, uses the original.
    nonisolated static func sizedPhotoURL(original: WikiImage?, thumbnail: WikiImage?) -> URL? {
        let originalURL = original?.source.flatMap(URL.init)
        if let width = original?.width, width <= photoWidth, let originalURL {
            return originalURL
        }
        if let source = thumbnail?.source,
           let range = source.range(of: #"/\d+px-"#, options: .regularExpression) {
            return URL(string: source.replacingCharacters(in: range, with: "/\(photoWidth)px-")) ?? originalURL
        }
        return originalURL ?? thumbnail?.source.flatMap(URL.init)
    }

    private func firstPhotoInArticle(encodedTitle: String) async -> URL? {
        guard let url = URL(string: "https://en.wikipedia.org/api/rest_v1/page/media-list/\(encodedTitle)"),
              let (data, response) = try? await URLSession.shared.data(for: wikiRequest(url)),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let list = try? JSONDecoder().decode(WikiMediaList.self, from: data)
        else { return nil }

        for item in list.items where item.type == "image" {
            // srcset entries look like "//upload.wikimedia.org/..."; take the largest
            guard let src = item.srcset?.last?.src else { continue }
            let candidate = URL(string: src.hasPrefix("//") ? "https:" + src : src)
            if let candidate, !isLogoOrDiagram(candidate) { return candidate }
        }
        return nil
    }

    private func isLogoOrDiagram(_ url: URL?) -> Bool {
        guard let path = url?.absoluteString.lowercased() else { return false }
        return path.contains(".svg") || path.contains("logo") || path.contains("map")
    }

    private func encodedTitle(_ title: String) -> String {
        title.replacingOccurrences(of: " ", with: "_")
            .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? title
    }

    // Wikipedia asks apps to identify themselves
    private func wikiRequest(_ url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue("Stamped-A-City-Passport/2.3 (iOS)", forHTTPHeaderField: "User-Agent")
        return request
    }

    // "Rockefeller Center (30 Rock)" → "Rockefeller Center"
    private func removingParenthetical(_ name: String) -> String {
        guard let open = name.firstIndex(of: "(") else { return name }
        return String(name[..<open]).trimmingCharacters(in: .whitespaces)
    }

    // Strip common prefixes that don't match Wikipedia titles
    // e.g. "The Empire State Building" → "Empire State Building"
    private func simplify(_ name: String) -> String {
        let prefixes = ["The ", "A ", "An "]
        for prefix in prefixes {
            if name.hasPrefix(prefix) {
                return String(name.dropFirst(prefix.count))
            }
        }
        return name
    }
}

// MARK: - Title overrides

extension WikimediaService {
    /// City name → Wikipedia article title, for cities whose plain name is a
    /// disambiguation page. Checked against the registry's landmarks (Portland is
    /// the one in Oregon, Victoria the one in British Columbia, and so on).
    nonisolated static let cityTitleOverrides: [String: String] = [
        "Austin": "Austin, Texas",
        "Bath": "Bath, Somerset",
        "Santa Fe": "Santa Fe, New Mexico",
        "Buffalo": "Buffalo, New York",
        "Cartagena": "Cartagena, Colombia",
        "Charleston": "Charleston, South Carolina",
        "Cork": "Cork (city)",
        "New York": "New York City",
        "Oak Park": "Oak Park, Illinois",
        "Orlando": "Orlando, Florida",
        "Phoenix": "Phoenix, Arizona",
        "Portland": "Portland, Oregon",
        "Queenstown": "Queenstown, New Zealand",
        "Savannah": "Savannah, Georgia",
        "Tulsa": "Tulsa, Oklahoma",
        "Victoria": "Victoria, British Columbia",
    ]

    /// Building ID → photo on Wikimedia Commons, for landmarks with no Wikipedia
    /// article of their own. Each is a free-licence photo of the building itself.
    nonisolated static let commonsPhotos: [String: String] = [
        // "Prince Street Post Office" by Eden, Janine and Jim, CC BY 2.0
        "nyc_apple_soho": "https://upload.wikimedia.org/wikipedia/commons/b/b0/Prince_Street_Post_Office_%287652826064%29.jpg",
    ]

    /// Building ID → Wikipedia article title, for landmarks whose app name doesn't
    /// lead to the right article (or to one with a photo). Sorted by city.
    /// Found and checked with tools/photo-audit: every title gives a real photo of
    /// the landmark. A few articles sit more than 2 km from the registry
    /// coordinates because those coordinates are off (see reports/manual-review.md).
    nonisolated static let titleOverrides: [String: String] = [
        // San Antonio
        "sanantonio_alamo": "Alamo Mission",
        "sanantonio_mission_san_jose": "Mission San José (Texas)",
        "sanantonio_mission_concepcion": "Mission Concepcion",
        "sanantonio_san_fernando_cathedral": "Cathedral of San Fernando (San Antonio)",
        "sanantonio_majestic_theatre": "Majestic Theatre (San Antonio)",

        // Santa Fe
        "santafe_san_miguel_chapel": "San Miguel Mission",

        // Liverpool
        "liverpool_st_georges_hall": "St George's Hall, Liverpool",
        "liverpool_royal_albert_dock": "Royal Albert Dock, Liverpool",

        // Agra
        "agra_itimad_ud_daulah": "Itmad Ud Daulah",
        "agra_jama_masjid": "Jama Mosque, Agra",

        // Ankara
        "ankara_grand_national_assembly": "Grand National Assembly of Turkey",

        // Accra
        "accra-ghana-national-museum": "National Museum of Ghana",   // Ghana National Museum
        "accra-kwame-nkrumah-mausoleum": "Kwame Nkrumah Memorial Park", // Kwame Nkrumah Mausoleum and Memorial Park

        // Addis Ababa
        "addis-african-union": "African Union Conference Center and Office Complex", // African Union headquarters building

        // Amman
        "amman-rainbow-street": "Rainbow Street",                    // Rainbow Street, Amman

        // Amsterdam
        "ams_centraal": "Amsterdam Centraal station",                // Amsterdam Centraal Station
        "ams_arcam": "Amsterdam Centre for Architecture",            // ARCAM
        "ams_eye_film": "Eye Filmmuseum",                            // Eye Film Institute
        "ams_scheepvaartmuseum": "Het Scheepvaartmuseum",            // National Maritime Museum
        "ams_nemo": "NEMO (museum)",                                 // NEMO Science Museum
        "ams_black_diamond": "The Rock (building)",                  // The Rock (Zuidas)
        "ams_royal_palace": "Royal Palace of Amsterdam",             // Royal Palace

        // Antwerp
        "antwerp_central_station": "Antwerpen-Centraal railway station", // Antwerp-Central Station
        "antwerp_port_house": "Port Authority Building (Antwerp)",   // Port House
        "antwerp_cathedral_of_our_lady": "Cathedral of Our Lady (Antwerp)", // Cathedral of Our Lady
        "antwerp_st_charles_borromeo_church": "St. Charles Borromeo Church, Antwerp", // St. Charles Borromeo Church
        "antwerp_st_james_church": "St. James' Church, Antwerp",     // St. James' Church
        "antwerp_st_pauls_church": "St. Paul's Church, Antwerp",     // St. Paul's Church

        // Asheville
        "nc_basilica_st_lawrence": "Basilica of St. Lawrence, Asheville", // Basilica of Saint Lawrence

        // Atlanta
        "atl-01": "Bank of America Plaza (Atlanta)",                 // Bank of America Plaza
        "atl-05": "Flatiron Building (Atlanta)",                     // Flatiron Building (English-American)
        "atl-08": "Swan House (Atlanta)",                            // Swan House
        "atl-07": "Fox Theatre (Atlanta)",                           // The Fox Theatre

        // Auckland
        "sky-tower-auckland": "Sky Tower (Auckland)",                // Sky Tower

        // Austin
        "atx-09": "St. Mary's Cathedral (Austin, Texas)",            // St. Mary's Cathedral
        "atx-08": "Austin City Hall (Austin, Texas)",                // Austin City Hall
        "atx-12": "Waterline (Austin)",                              // Waterline

        // Bali
        "bali-ulun-danu": "Pura Ulun Danu Bratan",                   // Pura Ulun Danu Beratan
        "bali-tirta-gangga": "Tirta Gangga",                         // Tirta Gangga Water Palace
        "bali-ubud-palace": "Ubud Palace",                           // Ubud Royal Palace (Puri Saren Agung)

        // Baltimore
        "baltimore_national_aquarium": "National Aquarium (Baltimore)", // National Aquarium

        // Barcelona
        "bcn_forum": "Forum Building",                               // Edifici Fòrum
        "bcn_macba": "Barcelona Museum of Contemporary Art",         // MACBA
        "bcn_santa_maria_mar": "Santa Maria del Mar, Barcelona",     // Santa Maria del Mar

        // Batam
        "batam-hang-nadim-t2": "Hang Nadim International Airport",   // Hang Nadim Terminal 2

        // Bath
        "uk_green_park_station": "Bath Green Park railway station",  // Green Park Station
        "uk_prior_park": "Prior Park",                               // Prior Park Mansion
        "uk_the_circus": "The Circus, Bath",                         // The Circus
        "uk_roman_baths": "Roman Baths (Bath)",                      // The Roman Baths

        // Beijing
        "pek_citic_tower": "China Zun",                              // CITIC Tower (China Zun)
        "pek_national_theatre": "National Centre for the Performing Arts (China)", // National Centre for the Performing Arts
        "pek_white_pagoda": "Miaoying Temple",                       // White Dagoba (Miaoying Temple)
        "pek_birds_nest": "Beijing National Stadium",                // National Stadium

        // Berlin
        "ber_chancellery": "Federal Chancellery of Germany",         // Federal Chancellery
        "ber_james_simon_galerie": "James Simon Gallery",            // James-Simon-Galerie

        // Bogotá
        "bogota-gold-museum": "Gold Museum, Bogotá",                 // Gold Museum (Bogotá)
        "bogota-la-candelaria": "La Candelaria, Bogotá",             // La Candelaria
        "bogota-museo-nacional": "National Museum of Colombia",      // Museo Nacional de Colombia

        // Boston
        "bos-15": "Federal Reserve Bank Building (Boston)",          // Federal Reserve Bank Building
        "bos-13": "Institute of Contemporary Art, Boston",           // Institute of Contemporary Art
        "bos-04": "Old State House (Boston)",                        // Old State House
        "bos-06": "Trinity Church (Boston)",                         // Trinity Church

        // Brasília
        "br_jk_memorial": "JK Memorial",                             // Memorial JK
        "br_pantheon_liberty": "Tancredo Neves Pantheon of the Fatherland and Freedom", // Pantheon of Liberty and Democracy

        // Brisbane
        "au_goma_brisbane": "Queensland Gallery of Modern Art",      // GOMA - Gallery of Modern Art, Brisbane

        // Budapest
        "budapest-szechenyi-bath": "Széchenyi thermal bath",         // Széchenyi Thermal Bath

        // Buffalo
        "buf_grain_elevators": "Concrete-Central Elevator",          // Concrete Central Grain Elevator
        "buf_guaranty_building": "Prudential Building (Buffalo, New York)", // Guaranty Building
        "buf_old_post_office": "Old Post Office (Buffalo, New York)", // Old Post Office (ECC City Campus)

        // Cairo
        "cai_iconic_tower": "Iconic Tower (Egypt)",                  // Iconic Tower

        // Campinas
        "cpq-metropolitan-cathedral": "Our Lady of the Conception Cathedral, Campinas", // Catedral Metropolitana

        // Cape Town
        "groot-constantia-manor": "Groot Constantia",                // Groot Constantia Manor House

        // Cartagena
        "co_cartagena_cathedral": "Cartagena Cathedral, Colombia",   // Cartagena Cathedral

        // Central Jakarta
        "jakarta-istiqlal": "Istiqlal Mosque, Jakarta",              // Istiqlal Mosque
        "jakarta-national-museum": "National Museum of Indonesia",   // National Museum (Gedung Gajah)

        // Chandigarh
        "chandigarh_secretariat": "Secretariat Building, Chandigarh", // Secretariat Building
        "chandigarh_government_museum": "Government Museum and Art Gallery, Chandigarh", // Government Museum and Art Gallery
        "chandigarh_gandhi_bhawan": "Gandhi Bhawan, Chandigarh",     // Gandhi Bhawan

        // Charleston
        "charleston_st_michaels_church": "St. Michael's Anglican Church (Charleston, South Carolina)", // St. Michael's Church
        "charleston_st_philips_church": "St. Philip's Church (Charleston, South Carolina)", // St. Philip's Church
        "charleston_old_exchange_provost_dungeon": "Exchange and Provost", // Old Exchange and Provost Dungeon
        "charleston_city_market": "City Market (Charleston, South Carolina)", // Charleston City Market

        // Chengdu
        "cn_jinli_ancient_street": "Jinli",                          // Jinli Ancient Street

        // Chicago
        "chi-03": "875 North Michigan Avenue",                       // 875 North Michigan
        "chi-07": "Aqua (Chicago)",                                  // Aqua Tower
        "chi-06": "Rookery Building",                                // The Rookery
        "chi-16": "Trump International Hotel and Tower (Chicago)",   // Trump International Hotel & Tower

        // Cleveland
        "cle-04": "Guardian Bank Building",                          // Guardian Building (668 Euclid)
        "cle-10": "Museum of Contemporary Art Cleveland",            // Museum of Contemporary Art (MOCA)
        "cle-03": "Cleveland Arcade",                                // The Arcade

        // Colombo
        "lk_independence_memorial_hall": "Independence Memorial Hall", // Independence Memorial Hall, Colombo

        // Columbus, Indiana
        "columbus_in_first_christian_church": "First Christian Church (Columbus, Indiana)", // First Christian Church
        "columbus_in_miller_house": "Miller House (Columbus, Indiana)", // Miller House
        "columbus_in_first_baptist_church": "First Baptist Church (Columbus, Indiana)", // First Baptist Church
        "columbus_in_fire_station_4": "Fire Station Number 4 (Columbus, Indiana)", // Fire Station No. 4
        "columbus_in_old_city_hall": "Columbus City Hall (Indiana)", // Columbus City Hall

        // Copenhagen
        "cph_blox": "Danish Architecture Centre",                    // BLOX (Danish Architecture Center)
        "cph_superkilen": "Superkilen",                              // Superkilen Park (Red Square)
        "cph_black_diamond": "Black Diamond (library)",              // The Black Diamond
        "cph_silo": "The Silo (Copenhagen)",                         // The Silo

        // Cork
        "crk-07": "Blackrock Castle",                                // Blackrock Castle Observatory
        "crk-11": "The Custom House, Cork",                          // Custom House (Port of Cork)

        // Cupertino
        "cup_mcclellan_ranch": "McClellan Ranch Preserve",           // McClellan Ranch Milk Barn

        // Curitiba
        "cwb-cathedral-basilica": "Cathedral Basilica Minor of Our Lady of Light, Curitiba", // Cathedral Basilica of Curitiba

        // Dakar
        "sn_grande_mosquee_dakar": "Grand Mosque of Dakar",          // Grande Mosquée de Dakar

        // Dallas
        "dal_bank_of_america": "Bank of America Plaza (Dallas)",     // Bank of America Plaza
        "dal_chase_tower": "Chase Tower (Dallas)",                   // Chase Tower
        "dal_jfk_memorial": "John Fitzgerald Kennedy Memorial",      // John F. Kennedy Memorial
        "dal_old_red": "Old Red Museum",                             // Old Red Courthouse

        // Denver
        "den-09": "Brown Palace Hotel (Denver)",                     // The Brown Palace Hotel
        "den-01": "Wells Fargo Center (Denver)",                     // Wells Fargo Center

        // Detroit
        "detroit_fox_theatre": "Fox Theatre (Detroit)",              // Fox Theatre
        "detroit_lafayette_towers": "Lafayette Towers Apartments East", // Lafayette Towers
        "detroit_michigan_central": "Michigan Central Station",      // Michigan Central
        "detroit_book_cadillac": "Westin Book Cadillac Hotel",       // Westin Book Cadillac
        "detroit_masonic_temple": "Detroit Masonic Temple",          // Masonic Temple

        // Dhaka
        "bd_shaheed_minar": "Shaheed Minar, Dhaka",                  // Shaheed Minar

        // Doha
        "doha-the-pearl": "The Pearl Island",                        // The Pearl, Qatar

        // Dubai
        "dxb_jumeirah_emirates": "Emirates Towers",                  // Jumeirah Emirates Towers
        "dxb_index_tower": "The Index (Dubai)",                      // The Index

        // Fort Worth
        "fort_worth_flatiron_building": "Flatiron Building (Fort Worth, Texas)", // Flatiron Building
        "fort_worth_sinclair_building": "Sinclair Building (Fort Worth)", // Sinclair Building
        "fort_worth_st_patrick_cathedral": "St. Patrick Cathedral (Fort Worth, Texas)", // St. Patrick Cathedral

        // Fortaleza
        "for-dragao-do-mar": "Dragão do Mar Center of Art and Culture", // Dragão do Mar Center

        // Glasgow
        "glasgow_the_lighthouse": "The Lighthouse, Glasgow",         // The Lighthouse
        "glasgow_queens_cross_church": "Queen's Cross Church, Glasgow", // Queen's Cross Church
        "glasgow_peoples_palace": "People's Palace, Glasgow",        // People's Palace

        // Granada
        "granada_royal_chapel": "Royal Chapel of Granada",           // Royal Chapel
        "granada_san_juan_de_dios_hospital": "San Juan de Dios Hospital (Granada)", // San Juan de Dios Hospital
        "granada_church_of_san_salvador": "Church of San Salvador (Granada)", // Church of San Salvador
        "granada_monastery_of_san_jeronimo": "Monasterio de San Jerónimo, Granada", // Monastery of San Jerónimo
        "granada_parque_de_las_ciencias": "Parque de las Ciencias (Granada)", // Parque de las Ciencias

        // Guadalajara
        "mx_guadalajara_cathedral": "Guadalajara Cathedral",         // Guadalajara Metropolitan Cathedral

        // Hamburg
        "hamburg_st_michaels_church": "St. Michael's Church, Hamburg", // St. Michael's Church
        "hamburg_st_nicholas_church": "St. Nicholas' Church, Hamburg", // St. Nicholas Church
        "hamburg_st_peters_church": "St. Peter's Church, Hamburg",   // St. Peter's Church
        "hamburg_st_catherines_church": "St. Catherine's Church, Hamburg", // St. Catherine's Church
        "hamburg_dammtor_station": "Hamburg Dammtor station",        // Hamburg Dammtor
        "hamburg_old_elbe_tunnel": "St. Pauli Elbe Tunnel",          // Old Elbe Tunnel

        // Hanoi
        "hanoi_temple_of_literature": "Temple of Literature, Hanoi", // Temple of Literature
        "hanoi_st_josephs_cathedral": "St. Joseph's Cathedral, Hanoi", // St. Joseph's Cathedral
        "hanoi_presidential_palace": "Presidential Palace, Hanoi",   // Presidential Palace
        "hanoi_keangnam_landmark_tower": "Landmark 72",              // Keangnam Hanoi Landmark Tower

        // Havana
        "havana-morro-castle": "Castillo de los Tres Reyes Del Morro", // Morro Castle

        // Hiroshima
        "hiroshima_atomic_bomb_dome": "Hiroshima Peace Memorial",    // Atomic Bomb Dome
        "hiroshima_memorial_cenotaph": "Hiroshima Peace Memorial Park", // Memorial Cenotaph
        "hiroshima_national_peace_memorial_hall": "Hiroshima National Peace Memorial Hall for the Atomic Bomb Victims", // Hiroshima National Peace Memorial Hall
        "hiroshima_world_peace_memorial_cathedral": "Assumption of Mary Cathedral, Hiroshima", // World Peace Memorial Cathedral

        // Hong Kong
        "hk_bank_of_china": "Bank of China Tower (Hong Kong)",       // Bank of China Tower
        "hk_convention_centre": "Hong Kong Convention and Exhibition Centre", // HK Convention and Exhibition Centre
        "hk_lippo_centre": "Lippo Centre (Hong Kong)",               // Lippo Centre

        // Honolulu
        "hnl-06": "IBM Building (Honolulu)",                         // IBM Building

        // Houston
        "hou-07": "TC Energy Center",                                // Bank of America Center
        "hou-01": "JPMorgan Chase Tower (Houston)",                  // JPMorgan Chase Tower

        // Johannesburg
        "johannesburg-constitution-hill": "Constitution Hill, Johannesburg", // Constitution Hill

        // Kansas City
        "kansas_city_jackson_county_courthouse": "Jackson County Courthouse (Kansas City, Missouri)", // Jackson County Courthouse
        "kansas_city_christopher_s_bond_bridge": "Christopher S. Bond Bridge (Kansas City, Missouri)", // Christopher S. Bond Bridge
        "kansas_city_community_christian_church": "Community Christian Church (Kansas City, Missouri)", // Community Christian Church

        // Kathmandu
        "np_garden_of_dreams": "Garden of Dreams",                   // Garden of Dreams, Kathmandu

        // Kraków
        "krakow_st_marys_basilica": "St. Mary's Basilica, Kraków",   // St. Mary's Basilica
        "krakow_cloth_hall": "Kraków Cloth Hall",                    // Cloth Hall
        "krakow_manggha_museum": "Manggha",                          // Manggha Museum
        "krakow_barbican": "Kraków Barbican",                        // Barbican
        "krakow_collegium_maius": "Collegium Maius, Kraków",         // Collegium Maius
        "krakow_church_of_saints_peter_and_paul": "Church of Saints Apostles Peter and Paul, Kraków", // Church of Saints Peter and Paul
        "krakow_ark_of_the_lord_church": "Church of Our Lady Queen of Poland, Kraków", // Ark of the Lord Church

        // Kyoto
        "kyo_heian_shrine": "Heian Shrine",                          // Heian Jingu Shrine
        "kyo_kyoto_kyocera_museum": "Kyoto Municipal Museum of Art", // Kyoto City Kyocera Museum of Art

        // Lagos
        "lagos-national-museum": "Nigerian National Museum",         // National Museum Lagos

        // Las Vegas
        "lv_circus_circus": "Circus Circus Las Vegas",               // Circus Circus Adventuredome
        "lv_encore": "Encore Las Vegas",                             // Encore at Wynn Las Vegas
        "lv_strator": "The Strat",                                   // The STRAT Hotel & Tower

        // Lima
        "convent-of-san-francisco": "Basilica and Convent of San Francisco, Lima", // Convent of San Francisco
        "palacio-de-gobierno": "Government Palace, Peru",            // Government Palace
        "utec-campus": "University of Engineering and Technology (Peru)", // UTEC Campus

        // Lisbon
        "portugal-pavilion": "Pavilhão de Portugal",                 // Portugal Pavilion

        // London
        "natural-history-museum": "Natural History Museum, London",  // Natural History Museum

        // Los Angeles
        "la_binoculars_building": "Binoculars Building",             // Chiat/Day 'Binoculars' Building
        "la_union_station": "Los Angeles Union Station",             // Union Station

        // Manaus
        "mao-rio-negro-palace": "Palácio Rio Negro, Manaus",         // Palácio Rio Negro
        "mao-justice-palace": "Palace of Justice, Manaus",           // Palace of Justice

        // Manila
        "manila-national-museum-fine-arts": "National Museum of Fine Arts (Manila)", // National Museum of Fine Arts (Philippines)

        // Marrakech
        "yves-saint-laurent-museum": "Yves Saint Laurent Museum in Marrakesh", // Musée Yves Saint Laurent

        // Marseille
        "marseille_unite_d_habitation": "Unité d'habitation",        // Unité d'Habitation
        "marseille_vieux_port_pavilion": "Old Port of Marseille",    // Vieux-Port Pavilion
        "marseille_fort_saint_jean": "Fort Saint-Jean (Marseille)",  // Fort Saint-Jean
        "marseille_abbey_of_saint_victor": "Abbey of St Victor, Marseille", // Abbey of Saint-Victor
        "marseille_city_hall": "Hôtel de Ville, Marseille",          // Marseille City Hall
        "marseille_saint_charles_station": "Marseille-Saint-Charles station", // Marseille-Saint-Charles Station

        // Medellín
        "co_jardin_botanico_medellin": "Botanical Garden of Medellín", // Jardín Botánico de Medellín
        "co_metrocable_medellin": "Metrocable (Medellín)",           // Metrocable Medellín
        "co_plaza_botero": "Botero Plaza",                           // Plaza Botero

        // Miami
        "mia-06": "Bacardi Buildings (Miami)",                       // Bacardi Building
        "mia-01": "Freedom Tower (Miami)",                           // Freedom Tower

        // Milan
        "mil_feltrinelli": "Feltrinelli Porta Volta",                // Fondazione Feltrinelli
        "mil_triennale": "Triennale di Milano",                      // Palazzo dell'Arte (Triennale)

        // Milwaukee
        "milwaukee_art_museum": "Quadracci Pavilion",                // Milwaukee Art Museum
        "milwaukee_war_memorial_center": "Milwaukee County War Memorial", // Milwaukee County War Memorial Center
        "milwaukee_mitchell_park_domes": "Mitchell Park Horticultural Conservatory", // Mitchell Park Domes
        "milwaukee_allen_bradley_clock_tower": "Rockwell Automation Headquarters and Allen-Bradley Clock Tower", // Allen-Bradley Clock Tower
        "milwaukee_pfister_hotel": "The Pfister Hotel",              // Pfister Hotel
        "milwaukee_iron_block_building": "Iron Block Building (Milwaukee, Wisconsin)", // Iron Block Building
        "milwaukee_villa_terrace": "Villa Terrace Museum and Gardens", // Villa Terrace

        // Minnesota
        "msp-13": "Basilica of Saint Mary (Minneapolis)",            // Basilica of Saint Mary
        "msp-03": "Cathedral of Saint Paul (Minnesota)",             // Cathedral of Saint Paul
        "msp-08": "Landmark Center (St. Paul)",                      // Landmark Center

        // Montreal
        "notre-dame-basilica": "Notre-Dame Basilica (Montreal)",     // Notre-Dame Basilica
        "montreal_schwartzs_deli": "Schwartz's",                     // Schwartz’s Deli
        "the-biosphere": "Montreal Biosphere",                       // The Biosphere (the name alone leads to Vernadsky's book)

        // Mumbai
        "bom_t2_terminal": "Chhatrapati Shivaji Maharaj International Airport", // Chhatrapati Shivaji Maharaj T2
        "bom_national_gallery": "National Gallery of Modern Art, Mumbai", // NGMA (Sir Cowasji Jehangir Hall)

        // Munich
        "munich_frauenkirche": "Frauenkirche, Munich",               // Frauenkirche
        "munich_new_town_hall": "New Town Hall (Munich)",            // New Town Hall
        "munich_st_peters_church": "St. Peter's Church, Munich",     // St. Peter's Church
        "munich_asam_church": "Asam Church, Munich",                 // Asam Church
        "munich_theatine_church": "Theatine Church, Munich",         // Theatine Church
        "munich_st_michaels_church": "St. Michael's Church, Munich", // St. Michael's Church
        "munich_national_theatre": "National Theatre (Munich)",      // National Theatre
        "munich_olympiastadion": "Olympiastadion (Munich)",          // Olympiastadion

        // Nairobi
        "gtc-office-tower": "Nairobi GTC Office Tower",              // GTC Office Tower
        "all-saints-cathedral": "All Saints' Cathedral, Nairobi",    // All Saints' Cathedral

        // Naples
        "nap-10": "Santa Chiara, Naples",                            // Basilica di Santa Chiara
        "nap-06": "Toledo station (Naples)",                         // Toledo Metro Station
        "nap-07": "Royal Palace of Naples",                          // Palazzo Reale (Royal Palace of Naples)

        // Nashville
        "nsh_batman_building": "AT&T Building (Nashville)",          // AT&T Building
        "nsh_belmont_mansion": "Belmont Mansion (Tennessee)",        // Belmont Mansion
        "nsh_customs_house": "Customs House (Nashville, Tennessee)", // U.S. Customs House
        "nsh_pinnacle_tower": "Symphony Place",                      // Pinnacle at Symphony Place
        "nsh_the_parthenon": "Parthenon (Nashville)",                // The Parthenon
        "nsh_union_station": "Union Station (Nashville)",            // Union Station Hotel

        // New Orleans
        "nola_contemporary_arts_center": "Contemporary Arts Center (New Orleans)", // Contemporary Arts Center
        "nola_st_louis_cathedral": "St. Louis Cathedral (New Orleans)", // St. Louis Cathedral
        "nola_custom_house": "United States Custom House (New Orleans)", // U.S. Custom House

        // New York
        "nyc_oculus": "World Trade Center station (PATH)",           // The Oculus
        "nyc-09": "Vessel (structure)",                              // The Vessel (Hudson Yards)
        "nyc-07": "Solomon R. Guggenheim Museum",                    // The Guggenheim Museum

        // Nice
        "fr_matisse_museum_nice": "Musée Matisse (Nice)",            // Matisse Museum

        // Orlando
        "orl_lake_eola_pagoda": "Lake Eola Park",                    // Chinese Pagoda at Lake Eola

        // Palm Springs
        "palm_springs_villa_hermosa": "Villa Hermosa (Palm Springs, California)", // Villa Hermosa
        "palm_springs_plaza_theatre": "Plaza Theatre (Palm Springs, California)", // Plaza Theatre

        // Paris
        "paris-sacre-coeur": "Sacré-Cœur, Paris",                    // Sacré-Cœur Basilica

        // Philadelphia
        "phi-13": "Masonic Temple (Philadelphia)",                   // Masonic Temple of Philadelphia

        // Phoenix
        "phx-05": "Chase Tower (Phoenix)",                           // Chase Tower
        "phx-09": "Orpheum Theatre (Phoenix, Arizona)",              // Orpheum Theatre
        "phx-08": "Arizona Science Center",                          // Science Center (Dorrance Planetarium)
        "phx-13": "St. Mary's Basilica (Phoenix)",                   // St. Mary's Basilica
        "phx-12": "Westward Ho (Phoenix, Arizona)",                  // Westward Ho

        // Pittsburgh
        "pit-06": "Union Trust Building (Pittsburgh)",               // Union Trust Building

        // Portland
        "pdx_custom_house": "United States Custom House (Portland, Oregon)", // Custom House
        "pdx_commonwealth_building": "Commonwealth Building (Portland, Oregon)", // The Commonwealth Building
        "pdx_union_station": "Portland Union Station",               // Union Station
        "pdx_wells_fargo": "Wells Fargo Center (Portland, Oregon)",  // Wells Fargo Center

        // Porto
        "porto_clerigos_tower": "Clérigos Church",                   // Clérigos Tower
        "porto_sao_bento_station": "São Bento railway station",      // São Bento Station
        "porto_serralves_museum": "Serralves",                       // Serralves Museum
        "porto_church_of_sao_francisco": "Church of São Francisco (Porto)", // Church of São Francisco
        "porto_capela_das_almas": "Chapel of Santa Catarina",        // Capela das Almas
        "porto_leca_swimming_pools": "Tidal pools of Leça de Palmeira", // Leça Swimming Pools
        "porto_faculty_of_architecture": "Faculty of Architecture of the University of Porto", // Faculty of Architecture (FAUP)

        // Porto Alegre
        "poa-farol-santander": "Farol Santander Porto Alegre",       // Farol Santander (Old Guardianship Bank)
        "poa-piratini": "Piratini Palace",                           // Palácio Piratini
        "poa-theatro-sao-pedro": "São Pedro Theatre",                // Theatro São Pedro
        "poa-viaduto-otavio-rocha": "Otávio Rocha Viaduct",          // Viaduto Otávio Rocha

        // Quebec City
        "ca_petit_champlain": "Petit Champlain",                     // Quartier Petit-Champlain

        // Reykjavik
        "is_blue_lagoon_iceland": "Blue Lagoon (geothermal spa)",    // Blue Lagoon Iceland

        // Riga
        "riga_house_of_the_blackheads": "House of the Blackheads (Riga)", // House of the Blackheads
        "riga_st_peters_church": "St. Peter's Church, Riga",         // St. Peter's Church
        "riga_three_brothers": "Three Brothers, Riga",               // Three Brothers
        "riga_nativity_cathedral": "Cathedral of the Nativity of Christ, Riga", // Nativity Cathedral
        "riga_cat_house": "Cat House, Riga",                         // Cat House
        "riga_albert_street": "Albert Street, Riga",                 // Albert Street

        // Rio de Janeiro
        "rio-christ-redeemer": "Christ the Redeemer (statue)",       // Christ the Redeemer
        "rio-cathedral": "Rio de Janeiro Cathedral",                 // Metropolitan Cathedral of Saint Sebastian
        "rio-teatro-municipal": "Theatro Municipal (Rio de Janeiro)", // Municipal Theatre
        "rio-mam": "Museum of Modern Art, Rio de Janeiro",           // Museum of Modern Art (MAM Rio)

        // Riyadh
        "ruh-03": "Al Faisaliah Tower",                              // Al Faisaliah Center
        "ruh-02": "Al Masmak Palace",                                // Al Masmak Fortress
        "ruh-09": "KAFD metro station",                              // KAFD Metro Station
        "ruh-11": "Public Investment Fund Tower",                    // PIF Tower

        // Rome
        "rom_maxxi": "MAXXI",                                        // MAXXI Museum

        // Rotterdam
        "rotterdam_cube_houses": "Cube house",                       // Cube Houses
        "rotterdam_depot_boijmans": "Depot Museum Boijmans Van Beuningen", // Depot Boijmans Van Beuningen
        "rotterdam_hotel_new_york": "Hotel New York (Rotterdam)",    // Hotel New York

        // San Diego
        "san_diego_santa_fe_depot": "Santa Fe Depot (San Diego)",    // Santa Fe Depot

        // San Francisco
        "sf-03": "San Francisco Ferry Building",                     // Ferry Building
        "sf_grace_cathedral": "Grace Cathedral, San Francisco",      // Grace Cathedral
        "sf-16": "Japanese Tea Garden (San Francisco)",              // Japanese Tea Garden
        "sf-20": "Levi's Plaza",                                     // Levi’s Plaza
        "sf-12": "Lombard Street (San Francisco)",                   // Lombard Street
        "sf-07": "Cathedral of Saint Mary of the Assumption (San Francisco)", // Saint Mary's Cathedral
        "sf-19": "Columbus Tower (San Francisco)",                   // Sentinel Building (Columbus Tower)

        // Santiago
        "bahai-temple-south-america": "Santiago Bahá'í Temple",      // Bahá'í Temple of South America
        "gabriela-mistral-cultural-center": "Centro Cultural Gabriela Mistral", // GAM (Gabriela Mistral Cultural Center)
        "museo-historico-nacional": "Museo Histórico Nacional (Chile)", // National History Museum

        // Savannah
        "savannah_cathedral_st_john_the_baptist": "Cathedral Basilica of St. John the Baptist (Savannah, Georgia)", // Cathedral Basilica of St. John the Baptist
        "savannah_mercer_house": "Mercer House (Savannah, Georgia)", // Mercer House
        "savannah_independent_presbyterian_church": "Independent Presbyterian Church (Savannah, Georgia)", // Independent Presbyterian Church
        "savannah_christ_church": "Christ Church (Savannah, Georgia)", // Christ Church

        // Seoul
        "ewha-campus-center": "Ewha Womans University",              // Ewha Womans University Campus Center
        "gt-tower-east": "Seocho Garak Tower East",                  // GT Tower East

        // Seville
        "es_real_alcazar_seville": "Alcázar of Seville",             // Real Alcázar of Seville

        // Shanghai
        "sha_china_art": "China Art Museum, Shanghai",               // China Art Museum
        "sha_customs_house": "Custom House, Shanghai",               // Customs House
        "sha_peace_hotel": "Peace Hotel",                            // Fairmont Peace Hotel
        "sha_jingan_temple": "Jing'an Temple",                       // Jing’an Temple

        // Singapore
        "sg_parkroyal_pickering": "Parkroyal Collection Pickering",  // PARKROYAL COLLECTION Pickering
        "sg_victoria_theatre": "Victoria Theatre and Concert Hall",  // Victoria Theatre & Concert Hall

        // St. Louis
        "stl-05": "City Museum (St. Louis, Missouri)",               // City Museum
        "stl-07": "Fox Theatre (St. Louis)",                         // The Fox Theatre
        "stl-13": "Jewel Box (St. Louis)",                           // The Jewel Box
        "stl-11": "Old Courthouse (St. Louis)",                      // The Old Courthouse
        "stl-08": "One Hundred Above the Park",                      // One Hundred (100 Above Park)

        // Surabaya
        "sub-cheng-hoo-mosque": "Cheng Ho Mosque (Surabaya)",        // Cheng Hoo Mosque
        "sub-al-akbar-mosque": "Al-Akbar Mosque",                    // Masjid Nasional Al-Akbar
        "sub-tunjungan-plaza": "Tunjungan Plaza",                    // Tunjungan Plaza 6

        // Sydney
        "syd_customs_house": "Customs House, Sydney",                // Customs House
        "syd_mca": "Museum of Contemporary Art Australia",           // Museum of Contemporary Art (MCA)
        "syd_anitpodes_tower": "Salesforce Tower (Sydney)",          // Salesforce Tower (Sydney Place)
        "syd_st_marys": "St Mary's Cathedral, Sydney",               // St Mary's Cathedral

        // São Paulo
        "br_altino_arantes": "Altino Arantes Building",              // Farol Santander (Altino Arantes Building)
        "br_masp": "São Paulo Museum of Art",                        // MASP (São Paulo Museum of Art)
        "br_mosteiro_sao_bento": "Mosteiro de São Bento (São Paulo)", // Saint Benedict Monastery
        "br_sesc_pompeia": "SESC Pompeia",                           // SESC Pompéia

        // Taipei
        "taipei-longshan-temple": "Longshan Temple (Taipei)",        // Longshan Temple, Taipei
        "taipei-elephant-mountain": "Xiangshan, Taipei",             // Xiangshan (Taipei)

        // Tangerang
        "tng-al-adzhom": "Al-Azhom Grand Mosque",                    // Al-Adzhom Grand Mosque
        "tng-soekarno-hatta-t3": "Soekarno–Hatta International Airport", // Soekarno-Hatta Terminal 3

        // Tel Aviv
        "tlv_great_synagogue": "Great Synagogue (Tel Aviv)",         // Great Synagogue
        "tlv_independence_hall": "Independence Hall (Israel)",       // Independence Hall (Dizengoff House)
        "tlv_opera_tower": "Opera Tower (Tel Aviv)",                 // Opera Tower

        // Tokyo
        "meiji-jingu": "Meiji Shrine",                               // Meiji Jingu Shrine
        "sensoji-temple": "Sensō-ji",                                // Sensō-ji Temple (Main Hall)

        // Toronto
        "brookfield-place": "Brookfield Place (Toronto)",            // Brookfield Place (Allen Lambert Galleria)
        "old-city-hall-toronto": "Old City Hall (Toronto)",          // Old City Hall

        // Valencia
        "valencia_mercado_central": "Mercado Central, Valencia",     // Mercado Central
        "valencia_estacio_del_nord": "Estació del Nord (Valencia)",  // Estació del Nord

        // Vancouver
        "yvr-15": "Westcoast Building",                              // The Qube
        "yvr-14": "Woodward's Building",                             // Woodward’s Building
        "yvr-06": "Museum of Anthropology at UBC",                   // Museum of Anthropology (MOA)
        "yvr-07": "BC Electric Building",                            // The Electra (B.C. Electric Building)

        // Victoria
        "vic-11": "Christ Church Cathedral (Victoria, British Columbia)", // Christ Church Cathedral
        "vic-15": "Market Square, Victoria",                         // Market Square
        "vic-07": "St. Andrew's Cathedral (Victoria, British Columbia)", // St. Andrew’s Cathedral
        "vic-09": "Old Victoria Custom House",                       // The Customs House
        "vic-06": "Greater Victoria Public Library",                 // Victoria Public Library (Central)

        // Vienna
        "dc-tower-1": "DC Towers",                                   // DC Tower 1
        "stephansdom": "St. Stephen's Cathedral, Vienna",            // St. Stephen's Cathedral

        // Washington D.C.
        "dc-06": "Washington National Cathedral",                    // National Cathedral
        "dc-08": "Washington Union Station",                         // Union Station DC

        // Xi'an
        "cn_muslim_quarter_xian": "Xi'an Muslim Quarter",            // Muslim Quarter, Xi'an

        // Zanzibar
        "tz_old_fort_zanzibar": "Old Fort of Zanzibar",              // Old Fort, Zanzibar
        "tz_stone_town": "Stone Town",                               // Stone Town, Zanzibar City
    ]

    /// Building IDs whose name only matches a *different* place on Wikipedia, and that
    /// have no article of their own. The app shows its placeholder instead of the wrong photo.
    nonisolated static let skipWikipedia: Set<String> = [
        "bcn_mercado",          // Barcelona / Mercat de Santa Caterina: redirects to a list with a Boqueria photo
        "cai_apple_tradeline_cfc", // Cairo / Apple Tradeline: Wikipedia has the fruit
        "campus_syracuse_carnegie_library", // Syracuse University / Carnegie Library: a portrait of Andrew Carnegie
        "dxb_opus",             // Dubai / The Opus: Wikipedia has the hip hop group
        "for-estoril",          // Fortaleza / Estoril: Wikipedia has Estoril, Portugal
        "johannesburg-vilakazi-street", // Johannesburg / Vilakazi Street: redirects to the poet it is named after
        "mia-03",               // Miami / The Carlyle: Wikipedia has the New York hotel
        "orl_suntrust_center",  // Orlando / Truist Plaza (SunTrust Center): Wikipedia has Atlanta's
        "vic-10",               // Victoria / Mayfair Shopping Centre: falls back to the city article
        // Campus buildings with no article of their own (sharedArticle in tools/campus-data), whose
        // bare name leads to another building or to the whole campus's article
        "campus_jhu_gilman_hall",        // Johns Hopkins / Gilman Hall: Wikipedia has UC Berkeley's
        "campus_jhu_eisenhower_library", // Johns Hopkins / Eisenhower Library: redirects to the Homewood campus article
        "campus_cmu_baker_hall",         // Carnegie Mellon / Baker Hall: redirects to another school's Baker Memorial Hall
        "campus_cmu_gates_hillman",      // Carnegie Mellon / Gates and Hillman Centers: redirects to the computer science school
        "campus_cranbrook_christ_church", // Cranbrook / Christ Church Cranbrook: redirects to the whole community's article (an Art Museum photo)
        "campus_cranbrook_institute_of_science", // Cranbrook / Institute of Science: redirects to the whole community's article
    ]
}

// MARK: - Decodable response shape

nonisolated private struct WikiAPIResponse: Decodable {
    /// "standard" for a normal article, "disambiguation" for a "may refer to" list
    let type: String?
    /// The article's title after redirects, e.g. "Montreal Biosphère" → "Montreal Biosphere"
    let title: String?
    let thumbnail: WikiImage?
    let originalimage: WikiImage?
    let extract: String?
}

nonisolated struct WikiImage: Decodable {
    let source: String?
    /// Pixel width, used to tell a huge original from one that's already phone-sized
    var width: Int? = nil
}

nonisolated private struct WikiMediaList: Decodable {
    let items: [Item]
    struct Item: Decodable {
        let type: String?
        let srcset: [Source]?
    }
    struct Source: Decodable {
        let src: String
    }
}

/// The langlinks answer: the same article's title in another language's Wikipedia
nonisolated private struct LangLinksResponse: Decodable {
    struct Query: Decodable { let pages: [Page]? }
    struct Page: Decodable { let langlinks: [Link]? }
    struct Link: Decodable { let title: String }
    let query: Query?
}
