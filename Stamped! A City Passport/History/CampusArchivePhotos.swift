//
//  CampusArchivePhotos.swift
//  Stamped! A City Passport
//
//  Historic photos a campus archive gave us permission to show, bundled with the app.
//  Michigan State University Archives signed a Permission to Display form on 2026-11-18
//  for exactly these 17 photos (docs/msu-archives/); any other photo needs a new request.
//  Detroit Public Library (Burton Historical Collection) approved these 22 Detroit photos
//  on 2026-11-20, for as long as the app is available, credited by collection and linked
//  to each item's page (docs/detroit-public-library/). DPL takes no responsibility for copyright.
//  Wayne State's Walter P. Reuther Library allowed this web-resolution Old Main photo (Wayne State
//  University Photograph Collection) on 2026-11-24, through updates while the app is free, credited
//  and linked to its page on their CONTENTdm platform (docs/reuther-library/). Freer House and the
//  Hilberry Theatre are in collections Molly handles; they wait for her answer.
//  Cleveland Public Library neither grants nor denies permission for its Digital Gallery and
//  asks only for a credit; these 5 were published before 1931 (docs/archive-outreach/).
//  Chicago: Library of Congress photos (public domain or "no known restrictions"), credited by
//  collection and linked to each item, since Chicago Public Library grants no permission.
//  The New York Public Library marks these 4 "No Copyright - United States" (public domain)
//  in its Digital Collections; credited and linked to each item.
//  Paris Musées releases these 6 Musée Carnavalet photos under CC0 and asks for a credit to
//  Paris Musées and the museum, with a link to its collections site.
//  Europeana and the Rijksmuseum: photos, prints and paintings each marked Public Domain or
//  CC0 by the institution that holds them, credited to it and linked to the record.
//

import Foundation

nonisolated enum CampusArchivePhotos {
    /// The credit the archive asked for
    static let msuCredit = "Michigan State University Archives"
    /// The archive asked us to link here, not to On the Banks (which will be taken down)
    static let msuLink = URL(string: "https://lib.msu.edu/ua")!

    static let dplBurtonCredit = "Burton Historical Collection, Detroit Public Library"
    static let dplAutomotiveCredit = "National Automotive History Collection, Detroit Public Library"

    private struct Entry {
        let file: String
        let caption: String
        var credit: String = msuCredit
        var link: URL = msuLink
    }

    /// A Detroit Public Library photo, linked to its own page in the digital collections
    private static func dpl(_ id: String, node: Int, _ caption: String,
                            credit: String = dplBurtonCredit) -> [Entry] {
        [Entry(file: "dpl_\(id)", caption: caption, credit: credit,
               link: URL(string: "https://digitalcollections.detroitpubliclibrary.org/node/\(node)")!)]
    }

    /// Building ID → its permitted photos
    private static let msu: [String: [Entry]] = [
        "campus_michstate_beaumont_tower": [Entry(file: "msu_A001043", caption: "Beaumont Tower being constructed, January 1929")],
        "campus_michstate_cowles_house": [Entry(file: "msu_A000483", caption: "Cowles House, ca. 1920")],
        "campus_michstate_union": [Entry(file: "msu_A000564", caption: "A side view of the Union, 1935")],
        "campus_michstate_linton_hall": [Entry(file: "msu_A006972_76", caption: "Linton Hall, ca. 1888")],
        "campus_michstate_eustace_cole_hall": [Entry(file: "msu_A006972_80", caption: "Horticultural Laboratory (Eustace–Cole Hall), ca. 1888")],
        "campus_michstate_cook_seevers_hall": [Entry(file: "msu_A006972_36", caption: "Agricultural Laboratory (now Cook Hall), ca. 1888")],
        "campus_michstate_chittenden_hall": [Entry(file: "msu_A000920", caption: "Forestry Building (Chittenden Hall)")],
        "campus_michstate_marshall_adams_hall": [Entry(file: "msu_A001314", caption: "Marshall Hall, ca. 1920")],
        "campus_michstate_morrill_hall_of_agriculture": [Entry(file: "msu_A000906", caption: "Agriculture Hall, May 15, 1911")],
        "campus_michstate_msu_museum": [Entry(file: "msu_A001570", caption: "The exterior of the museum")],
        "campus_michstate_main_library": [Entry(file: "msu_A001571", caption: "An aerial view of the Main Library")],
        "campus_michstate_spartan_stadium": [Entry(file: "msu_A000366", caption: "Aerial view of the stadium, 1939")],
        "campus_michstate_demonstration_hall": [Entry(file: "msu_A000650", caption: "Demonstration Hall")],
        "campus_michstate_jenison_fieldhouse": [Entry(file: "msu_A001064", caption: "A view of Jenison Fieldhouse")],
        "campus_michstate_munn_ice_arena": [Entry(file: "msu_A009333", caption: "Recreational skating at Munn Ice Arena, November 11, 1994")],
        "campus_michstate_abrams_planetarium": [Entry(file: "msu_A003525", caption: "Abrams Planetarium exhibits, January 23, 1964")],
        "campus_michstate_breslin_center": [Entry(file: "msu_A009957", caption: "Breslin Center construction, July 13, 1988")],
    ]

    static let cplCredit = "Cleveland Public Library Digital Gallery"

    /// A Cleveland Public Library Digital Gallery photo, linked to its own page
    private static func cpl(_ id: Int, _ caption: String) -> [Entry] {
        [Entry(file: "cpl_\(id)", caption: caption, credit: cplCredit,
               link: URL(string: "https://cplorg.contentdm.oclc.org/digital/collection/p4014coll18/id/\(id)")!)]
    }

    static let nyplCredit = "The New York Public Library Digital Collections"

    /// A New York Public Library photo, linked to its own page in the Digital Collections
    private static func nypl(_ imageID: String, item: String, _ caption: String) -> [Entry] {
        [Entry(file: "nypl_\(imageID)", caption: caption, credit: nyplCredit,
               link: URL(string: "https://digitalcollections.nypl.org/items/\(item)")!)]
    }

    /// Building ID → its New York Public Library photo
    private static let newYork: [String: [Entry]] = [
        "nyc-04": nypl("836609", item: "e629ed10-c55a-012f-832f-58d385a7bc34",
                       "Flat Iron Building, New York, Detroit Publishing Co. postcard, ca. 1913"),
        "nyc-05": nypl("1648996", item: "5e66b3e8-fffa-d471-e040-e00a180654d7",
                       "Woolworth Building under construction, July 1912, by Irving Underhill"),
        "nyc-02": nypl("482796", item: "510d47d9-4f7b-a3d9-e040-e00a18064a99",
                       "The Chrysler Building from East 39th Street, 1938, by Berenice Abbott"),
        "nyc-06": nypl("482746", item: "510d47d9-4f43-a3d9-e040-e00a18064a99",
                       "Rockefeller Center from 444 Madison Avenue, 1937, by Berenice Abbott"),
    ]

    static let parisMuseesCredit = "Musée Carnavalet, Histoire de Paris / Paris Musées"

    /// A Paris Musées (Musée Carnavalet) photo, linked to its own page in the collections
    private static func carnavalet(_ node: Int, _ caption: String) -> [Entry] {
        [Entry(file: "pm_\(node)", caption: caption, credit: parisMuseesCredit,
               link: URL(string: "https://www.parismuseescollections.paris.fr/node/\(node)")!)]
    }

    /// Building ID → its Paris Musées photo
    private static let paris: [String: [Entry]] = [
        "paris-eiffel-tower": carnavalet(78191, "Construction of the Eiffel Tower"),
        "paris-sacre-coeur": carnavalet(130586, "Construction of the Sacré-Cœur basilica, ca. 1895"),
        "paris-arc-de-triomphe": carnavalet(490926, "The Arc de Triomphe from the Avenue de la Grande Armée, 1871"),
        "paris-palais-garnier": carnavalet(490866, "The Palais Garnier under construction, with Paris Commune posters, 1871"),
        "paris-pantheon": carnavalet(91879, "Restoration work on the Panthéon, 1871"),
        "paris-sainte-chapelle": carnavalet(131587, "The Sainte-Chapelle at the Palais de Justice, ca. 1851"),
        "paris-louvre-pyramid": carnavalet(151759, "The Pavillon de l'Horloge in the Louvre's Cour Carrée, before the pyramid"),
    ]

    /// A public-domain or CC0 image found through Europeana, credited to the institution that holds it
    private static func europeana(_ file: String, _ page: String, _ caption: String,
                                  provider: String, licence: String) -> [Entry] {
        [Entry(file: file, caption: caption, credit: "\(provider) · \(licence) · Europeana", link: URL(string: page)!)]
    }

    /// A public-domain Rijksmuseum photo
    private static func rijksmuseum(_ file: String, _ page: String, _ caption: String) -> [Entry] {
        [Entry(file: file, caption: caption, credit: "Rijksmuseum · Public domain", link: URL(string: page)!)]
    }

    /// Building ID → its Europeana or Rijksmuseum image
    private static let europe: [String: [Entry]] = [
        "rom_colosseum": europeana("eu_rom_colosseum", "https://www.europeana.eu/item/2020903/KMS1776", "View of the interior of the Colosseum, painting by C. W. Eckersberg, 1816",
                         provider: "National Gallery of Denmark", licence: "Public domain"),
        "bcn_hospital_sant_pau": europeana("eu_bcn_hospital_sant_pau", "https://www.europeana.eu/item/773/https___catalonica_bnc_cat_catalonicahub_lod_oai_mdc_csuc_cat_bcsalvany____932_ent0", "Pavilions of the Hospital de Sant Pau, 1912",
                         provider: "Digital Memory of Catalonia", licence: "Public domain"),
        "bcn_santa_maria_mar": europeana("eu_bcn_santa_maria_mar", "https://www.europeana.eu/item/773/https___catalonica_bnc_cat_catalonicahub_lod_oai_mdc_csuc_cat_bcsalvany____6707_ent0", "The bell tower of Santa Maria del Mar, 1921",
                         provider: "Digital Memory of Catalonia", licence: "Public domain"),
        "nap-01": europeana("eu_nap-01", "https://www.europeana.eu/item/2020903/KKSgb2908", "Castel dell'Ovo, drawing, 1839",
                         provider: "National Gallery of Denmark", licence: "Public domain"),
        "athens-acropolis": europeana("eu_athens-acropolis", "https://www.europeana.eu/item/2059209/5476_11204625163_c41e7f75da_o_jpg", "The Temple of Athena Nike on the Acropolis, engraving, 1890",
                         provider: "The British Library", licence: "Public domain"),
        "florence-ponte-vecchio": europeana("eu_florence-ponte-vecchio", "https://www.europeana.eu/item/90402/RP_P_1954_519", "Ponte Vecchio, etching, 1914",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "dublin-ha-penny-bridge": europeana("eu_dublin-ha-penny-bridge", "https://www.europeana.eu/item/2063628/IRE_280_001", "The Ha'penny Bridge, watercolour, 1818",
                         provider: "National Library of Ireland", licence: "Public domain"),
        "zurich-grossmunster": europeana("eu_zurich-grossmunster", "https://www.europeana.eu/item/2059209/5534_11147967504_776f935195_o_jpg", "The Grossmünster, engraving, 1881",
                         provider: "The British Library", licence: "Public domain"),
        "munich_feldherrnhalle": europeana("eu_munich_feldherrnhalle", "https://www.europeana.eu/item/90402/RP_F_F01131_B", "Odeonsplatz with the Feldherrnhalle and the Theatinerkirche, 1897",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "hamburg_kunsthalle": europeana("eu_hamburg_kunsthalle", "https://www.europeana.eu/item/90402/RP_F_F05966", "The Hamburger Kunsthalle, stereo photograph, ca. 1876",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "valencia_torres_de_serranos": europeana("eu_valencia_torres_de_serranos", "https://www.europeana.eu/item/343/https___hispana_mcu_es_lod_oai_bivaldi_gva_es_9778_ent0", "Torres de Serranos, ca. 1888",
                         provider: "Valencian Digital Library", licence: "Public domain"),
        "valencia_mercado_de_colon": europeana("eu_valencia_mercado_de_colon", "https://www.europeana.eu/item/343/https___hispana_mcu_es_lod_oai_bivaldi_gva_es_9096_ent0", "Mercado de Colón, postcard, ca. 1920",
                         provider: "Valencian Digital Library", licence: "Public domain"),
        "rotterdam_laurenskerk": europeana("eu_rotterdam_laurenskerk", "https://www.europeana.eu/item/90402/RP_P_1914_186", "The Laurenskerk, print, 1906",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "granada_alhambra": europeana("eu_granada_alhambra", "https://www.europeana.eu/item/10501/bib_rnod_35599", "The Court of the Lions, Alhambra, print, ca. 1838",
                         provider: "National Library of Portugal", licence: "Public domain"),
        "granada_generalife": europeana("eu_granada_generalife", "https://www.europeana.eu/item/773/https___catalonica_bnc_cat_catalonicahub_lod_oai_mdc_csuc_cat_gravatsBRUB____430_ent0", "Garden of the Generalife, photograph by Schwartz, 19th century",
                         provider: "Digital Memory of Catalonia", licence: "Public domain"),
        "marseille_palais_longchamp": europeana("eu_marseille_palais_longchamp", "https://www.europeana.eu/item/2024903/photography_ProvidedCHO_KU_Leuven_9989063160101488", "Palais Longchamp, lantern slide, ca. 1862",
                         provider: "Catholic University of Leuven", licence: "Public domain"),
        "ams_royal_palace": rijksmuseum("rijks_ams_royal_palace", "https://www.rijksmuseum.nl/nl/collectie/object/RP-F-00-936--eaebcbbbac09da96efbbca7a4f98ccc3", "The Royal Palace on Dam Square, April 21, 1879"),
        "ams_centraal": rijksmuseum("rijks_ams_centraal", "https://www.rijksmuseum.nl/nl/collectie/object/RP-F-00-765--45909940d1e510bd8bcb9f031f652b4f", "Centraal Station and the Sint-Nicolaaskerk, ca. 1880–1900"),
        "ams_westerkerk": rijksmuseum("rijks_ams_westerkerk", "https://www.rijksmuseum.nl/nl/collectie/object/RP-F-00-775--f245b4943d7e5c7f1a473ca8daa89aa1", "The Prinsengracht with the Westerkerk, ca. 1880–1900"),
        "ams_beurs_van_berlage": rijksmuseum("rijks_ams_beurs_van_berlage", "https://www.rijksmuseum.nl/nl/collectie/object/BI-B-71-10--2dd641a55b302c344ef6d5722a23afa3", "The Damrak façade of the Beurs van Berlage, 1903"),
        "ber_brandenburg_gate": europeana("eu_ber_brandenburg_gate", "https://www.europeana.eu/item/90402/RP_F_F19927", "The Brandenburg Gate, 1891",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "ams_rijksmuseum": europeana("eu_ams_rijksmuseum", "https://www.europeana.eu/item/90402/RP_F_2006_22_41", "The Rijksmuseum from the Singelgracht, 1904",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "ams_scheepvaartmuseum": europeana("eu_ams_scheepvaartmuseum", "https://www.europeana.eu/item/90402/RP_P_1915_553", "'s Lands Zeemagazijn (now the Maritime Museum), print, ca. 1825",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "bcn_palau_musica": europeana("eu_bcn_palau_musica", "https://www.europeana.eu/item/773/https___catalonica_bnc_cat_catalonicahub_lod_oai_mdc_csuc_cat_bcsalvany____1280_ent0", "A corridor in the Palau de la Música Catalana, 1913",
                         provider: "Digital Memory of Catalonia", licence: "Public domain"),
        "tower-of-london": europeana("eu_tower-of-london", "https://www.europeana.eu/item/90402/RP_P_1884_A_8130", "The chapel in the Tower of London, print, ca. 1830",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "stephansdom": europeana("eu_stephansdom", "https://www.europeana.eu/item/15508/https___id_kulturpool_at_e492ba7b_70be_496d_a817_1ef628e6e22d_cho", "St. Stephen's Cathedral, drawing, 1905",
                         provider: "The Albertina Museum", licence: "Public domain"),
        "belem-tower": europeana("eu_belem-tower", "https://www.europeana.eu/item/10501/bib_rnod_30767", "Torre de Belém, 1897",
                         provider: "National Library of Portugal", licence: "Public domain"),
        "jeronimos-monastery": europeana("eu_jeronimos-monastery", "https://www.europeana.eu/item/10501/bib_rnod_42384", "The cloister of the Jerónimos Monastery, print, ca. 1840",
                         provider: "National Library of Portugal", licence: "Public domain"),
        "edinburgh-castle": europeana("eu_edinburgh-castle", "https://www.europeana.eu/item/2059209/5528_11306574955_bf4c9f9fbe_o_jpg", "Edinburgh Castle, engraving, 1885",
                         provider: "The British Library", licence: "Public domain"),
        "venice-st-marks": europeana("eu_venice-st-marks", "https://www.europeana.eu/item/2059209/5521_11213900526_5fcfb404f1_o_jpg", "St Mark's Basilica, engraving, 1891",
                         provider: "The British Library", licence: "Public domain"),
        "helsinki-market-square": europeana("eu_helsinki-market-square", "https://www.europeana.eu/item/90402/RP_F_2007_357_77", "The Societetshuset (City Hall) on the Market Square, 1898",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "warsaw-old-town": europeana("eu_warsaw-old-town", "https://www.europeana.eu/item/0940415/_nnTtVS7", "Old Town Market Square on a weekday, 1903",
                         provider: "Mazowsze Digital Library", licence: "Public domain"),
        "warsaw-royal-castle": europeana("eu_warsaw-royal-castle", "https://www.europeana.eu/item/0940405/_nnhRc1Z", "The Knights' Hall in the Royal Castle, 1929",
                         provider: "Digital Library of the Warsaw University", licence: "Public domain"),
        "es_torre_del_oro": europeana("eu_es_torre_del_oro", "https://www.europeana.eu/item/991/https___catalonica_bnc_cat_catalonicahub_lod_oai_cdm21055_contentdm_oclc_org_vistes____1177_ent0", "Torre del Oro, print, ca. 1820",
                         provider: "Cartographic and Geological Institute of Catalonia", licence: "Public domain"),
        "ru_peterhof_palace": europeana("eu_ru_peterhof_palace", "https://www.europeana.eu/item/90402/RP_F_2007_357_37", "Peterhof Palace and its fountains, 1898",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "munich_st_michaels_church": europeana("eu_munich_st_michaels_church", "https://www.europeana.eu/item/15508/https___id_kulturpool_at_e607b697_734b_4767_b75f_122d94ad20b5_cho", "In front of St. Michael's Church, painting, 1853",
                         provider: "The Albertina Museum", licence: "Public domain"),
        "munich_glyptothek": europeana("eu_munich_glyptothek", "https://www.europeana.eu/item/90402/RP_F_2004_262_24_2", "The Glyptothek, ca. 1865",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "hamburg_city_hall": europeana("eu_hamburg_city_hall", "https://www.europeana.eu/item/2048429/item_UPRVACYHOJL5F47QDTULS4FKLANZCOGM", "Hamburg City Hall, print, 1902",
                         provider: "Museum of Arts and Crafts, Hamburg", licence: "CC0"),
        "valencia_cathedral": europeana("eu_valencia_cathedral", "https://www.europeana.eu/item/343/https___hispana_mcu_es_lod_oai_bivaldi_gva_es_9783_ent0", "The Puerta del Palau of Valencia Cathedral, ca. 1870",
                         provider: "Valencian Digital Library", licence: "Public domain"),
        "valencia_lonja_de_la_seda": europeana("eu_valencia_lonja_de_la_seda", "https://www.europeana.eu/item/343/https___hispana_mcu_es_lod_oai_bivaldi_gva_es_7325_ent0", "La Lonja, ca. 1870",
                         provider: "Valencian Digital Library", licence: "Public domain"),
        "valencia_torres_de_quart": europeana("eu_valencia_torres_de_quart", "https://www.europeana.eu/item/343/https___hispana_mcu_es_lod_oai_bivaldi_gva_es_11047_ent0", "Torres de Quart, postcard, ca. 1912",
                         provider: "Valencian Digital Library", licence: "Public domain"),
        "valencia_palace_marques_de_dos_aguas": europeana("eu_valencia_palace_marques_de_dos_aguas", "https://www.europeana.eu/item/343/https___hispana_mcu_es_lod_oai_bivaldi_gva_es_9179_ent0", "Palace of the Marqués de Dos Aguas, postcard, 1927",
                         provider: "Valencian Digital Library", licence: "Public domain"),
        "antwerp_cathedral_of_our_lady": europeana("eu_antwerp_cathedral_of_our_lady", "https://www.europeana.eu/item/90402/RP_T_2003_13", "Cathedral of Our Lady, drawing, ca. 1890",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "antwerp_vleeshuis": europeana("eu_antwerp_vleeshuis", "https://www.europeana.eu/item/90402/RP_P_1968_266", "The Vleeshuis, print, 1912",
                         provider: "Rijksmuseum", licence: "Public domain"),
        "porto_clerigos_tower": europeana("eu_porto_clerigos_tower", "https://www.europeana.eu/item/10501/bib_rnod_30182", "Torre dos Clérigos, ca. 1885",
                         provider: "National Library of Portugal", licence: "Public domain"),
        "uk_roman_baths": europeana("eu_uk_roman_baths", "https://www.europeana.eu/item/90402/RP_F_2009_123_3", "Visitors at the Roman Baths, 1921",
                         provider: "Rijksmuseum", licence: "Public domain"),
    ]

    /// A public-domain image on Wikimedia Commons, credited to the institution that holds the original
    private static func commons(_ file: String, _ page: String, _ caption: String,
                                institution: String, licence: String) -> [Entry] {
        [Entry(file: file, caption: caption, credit: "\(institution) · \(licence) · Wikimedia Commons", link: URL(string: page)!)]
    }

    /// Building ID → its Wikimedia Commons image (Sydney: State Library of NSW and National Library of Australia)
    private static let commonsPhotos: [String: [Entry]] = [
        "syd_harbour_bridge": commons("commons_syd_harbour_bridge", "https://commons.wikimedia.org/wiki/File:SLNSW_42880_View_of_the_Sydney_Harbour_Bridge_from_the_north_side_showing_the_arch_completed_and_Dorman_Longs_workshop_in_foreground.jpg", "The arch just completed, seen from the north side, August 1930",
                       institution: "State Library of New South Wales", licence: "Public domain"),
        "syd_qvb": commons("commons_syd_qvb", "https://commons.wikimedia.org/wiki/File:SLNSW_796856_Victoria_Markets_Queen_Victoria_Building_Sydney.jpg", "Queen Victoria Markets (now the QVB), ca. 1900–1927",
                       institution: "State Library of New South Wales", licence: "Public domain"),
        "syd_art_gallery": commons("commons_syd_art_gallery", "https://commons.wikimedia.org/wiki/File:National_Art_Gallery_of_New_South_Wales,_ca._1900-1910_-_Star_Photo_Co._(3572499330).jpg", "National Art Gallery of New South Wales, ca. 1900–1910",
                       institution: "State Library of New South Wales", licence: "Public domain"),
        "syd_st_marys": commons("commons_syd_st_marys", "https://commons.wikimedia.org/wiki/File:Construction,_St._Mary%27s_Cathedral,_Sydney,_1920s.jpg", "St Mary's Cathedral under construction, 1920s",
                       institution: "State Library of New South Wales", licence: "No restrictions"),
        "syd_customs_house": commons("commons_syd_customs_house", "https://commons.wikimedia.org/wiki/File:Customs_House_Circular_Quay_Sydney.jpg", "Customs House, Circular Quay, 1913",
                       institution: "National Library of Australia", licence: "Public domain"),
        "syd_town_hall": commons("commons_syd_town_hall", "https://commons.wikimedia.org/wiki/File:Town_Hall,_Sydney,_Inauguration_of_Australian_Commonwealth.jpg", "Sydney Town Hall lit up for the inauguration of the Commonwealth, January 1, 1901",
                       institution: "State Library of New South Wales", licence: "Public domain"),
    ]

    // Library of Congress Photochrom Print Collection (no known restrictions on publication),
    // Getty Museum Open Content (CC0), and public-domain photos on Wikimedia Commons for
    // Canada, Asia and Latin America. A landmark can have several bundled images.
    private static let photochrom: [String: [Entry]] = [
        "uk_bath_abbey": [Entry(file: "pc_uk_bath_abbey", caption: "Bath Abbey, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017659171/")!)],
        "ber_reichstag": [Entry(file: "pc_ber_reichstag", caption: "Reichstag, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002713608/")!)],
        "ber_kaiser_wilhelm": [Entry(file: "pc_ber_kaiser_wilhelm", caption: "Kaiser Wilhelm Memorial Church, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002713617/")!)],
        "pek_temple_heaven": [Entry(file: "pc_pek_temple_heaven", caption: "Temple of Heaven, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017658059/")!)],
        "mil_duomo": [Entry(file: "pc_mil_duomo", caption: "Piazza del Duomo and Milan Cathedral, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001700886/")!)],
        "rom_pantheon": [Entry(file: "pc_rom_pantheon", caption: "The Pantheon, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660214/")!)],
        "rom_castel_sant": [Entry(file: "pc_rom_castel_sant", caption: "Castel Sant'Angelo and bridge, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001700934/")!)],
        "bcn_catedral": [Entry(file: "pc_bcn_catedral", caption: "Barcelona Cathedral facade, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660376/")!)],
        "cai_mosque_madrasa_sultan_hassan": [Entry(file: "pc_cai_mosque_madrasa_sultan_hassan", caption: "Sultan Hassan Mosque, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017657142/")!)],
        "crk-01": [Entry(file: "pc_crk-01", caption: "St. Fin Barre's Cathedral, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002717384/")!)],
        "crk-07": [Entry(file: "pc_crk-07", caption: "Blackrock Castle, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002717374/")!)],
        "nap-05": [Entry(file: "pc_nap-05", caption: "Certosa di San Martino cloister, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001700898/")!)],
        "paris-eiffel-tower": [Entry(file: "pc_paris-eiffel-tower", caption: "Eiffel Tower, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001698582/")!)],
        "paris-arc-de-triomphe": [Entry(file: "pc_paris-arc-de-triomphe", caption: "Arc de Triomphe, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001698547/")!)],
        "paris-pantheon": [Entry(file: "pc_paris-pantheon", caption: "The Panthéon, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001698512/")!)],
        "paris-sainte-chapelle": [Entry(file: "pc_paris-sainte-chapelle", caption: "Sainte-Chapelle interior, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001698536/")!)],
        "st-pauls-cathedral": [Entry(file: "pc_st-pauls-cathedral", caption: "St. Paul's Cathedral, west front, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696932/")!)],
        "palace-of-westminster": [Entry(file: "pc_palace-of-westminster", caption: "Houses of Parliament from the river, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696921/")!)],
        "tower-of-london": [Entry(file: "pc_tower-of-london", caption: "Tower of London, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696927/")!)],
        "ist_topkapi_palace": [Entry(file: "pc_ist_topkapi_palace", caption: "Imperial Gate, Topkapı Palace, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2003653108/")!)],
        "ist_hagia_sophia": [Entry(file: "pc_ist_hagia_sophia", caption: "Hagia Sophia, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2003653107/")!)],
        "ist_suleymaniye": [Entry(file: "pc_ist_suleymaniye", caption: "Süleymaniye Mosque, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2003653113/")!)],
        "ist_chora_mosque": [Entry(file: "pc_ist_chora_mosque", caption: "Chora (Kariye) Mosque, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2003653114/")!)],
        "schonbrunn-palace": [Entry(file: "pc_schonbrunn-palace", caption: "Schönbrunn Palace, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002708400/")!)],
        "belem-tower": [Entry(file: "pc_belem-tower", caption: "Belém Tower, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660300/")!)],
        "jeronimos-monastery": [Entry(file: "pc_jeronimos-monastery", caption: "Jerónimos Monastery cloister, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660301/")!)],
        "charles-bridge": [Entry(file: "pc_charles-bridge", caption: "Charles Bridge, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017659163/")!)],
        "athens-parthenon": [Entry(file: "pc_athens-parthenon", caption: "The Parthenon, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017658100/")!)],
        "athens-zeus-temple": [Entry(file: "pc_athens-zeus-temple", caption: "Temple of Olympian Zeus, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017658102/")!)],
        "edinburgh-castle": [Entry(file: "pc_edinburgh-castle", caption: "Edinburgh Castle and Esplanade, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660374/")!)],
        "edinburgh-holyrood": [Entry(file: "pc_edinburgh-holyrood", caption: "Holyrood Palace, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001705992/")!)],
        "florence-cathedral": [Entry(file: "pc_florence-cathedral", caption: "Florence Cathedral and campanile, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001700795/")!)],
        "venice-rialto-bridge": [Entry(file: "pc_venice-rialto-bridge", caption: "Rialto Bridge, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001701016/")!)],
        "venice-bridge-of-sighs": [Entry(file: "pc_venice-bridge-of-sighs", caption: "Bridge of Sighs, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001700996/")!)],
        "venice-grand-canal": [Entry(file: "pc_venice-grand-canal", caption: "Grand Canal, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001701076/")!)],
        "venice-st-marks": [Entry(file: "pc_venice-st-marks", caption: "St Mark's Basilica and the clock, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001701003/")!)],
        "madrid-prado": [Entry(file: "pc_madrid-prado", caption: "Museo del Prado, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660768/")!)],
        "madrid-royal-palace": [Entry(file: "pc_madrid-royal-palace", caption: "Royal Palace, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660761/")!)],
        "madrid-plaza-mayor": [Entry(file: "pc_madrid-plaza-mayor", caption: "Plaza Mayor, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660767/")!)],
        "dublin-st-patricks": [Entry(file: "pc_dublin-st-patricks", caption: "St. Patrick's Cathedral, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002717396/")!)],
        "stockholm-skansen": [Entry(file: "pc_stockholm-skansen", caption: "Skansen, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001700740/")!)],
        "brussels-manneken-pis": [Entry(file: "pc_brussels-manneken-pis", caption: "Manneken Pis, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697919/")!)],
        "brussels-royal-palace": [Entry(file: "pc_brussels-royal-palace", caption: "Royal Palace of Brussels, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697910/")!)],
        "brussels-grand-place": [Entry(file: "pc_brussels-grand-place", caption: "Grand Place, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697914/")!)],
        "at_hohensalzburg": [Entry(file: "pc_at_hohensalzburg", caption: "Hohensalzburg Fortress, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002710952/")!)],
        "at_hellbrunn_palace": [Entry(file: "pc_at_hellbrunn_palace", caption: "Hellbrunn Palace, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002710960/")!)],
        "es_real_alcazar_seville": [Entry(file: "pc_es_real_alcazar_seville", caption: "Real Alcázar, Patio de las Doncellas, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660794/")!)],
        "es_seville_cathedral": [Entry(file: "pc_es_seville_cathedral", caption: "Seville Cathedral and Giralda, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660791/")!)],
        "ru_peter_paul_fortress": [Entry(file: "pc_ru_peter_paul_fortress", caption: "Peter and Paul Cathedral, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697502/")!)],
        "munich_frauenkirche": [Entry(file: "pc_munich_frauenkirche", caption: "Frauenkirche, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696142/")!)],
        "munich_nymphenburg_palace": [Entry(file: "pc_munich_nymphenburg_palace", caption: "Nymphenburg Palace, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660090/")!)],
        "valencia_miguelete_tower": [Entry(file: "pc_valencia_miguelete_tower", caption: "El Miguelete, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660342/")!)],
        "glasgow_cathedral": [Entry(file: "pc_glasgow_cathedral", caption: "Glasgow Cathedral, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001706003/")!)],
        "antwerp_city_hall": [Entry(file: "pc_antwerp_city_hall", caption: "City Hall on the Grote Markt, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697875/")!)],
        "antwerp_het_steen": [Entry(file: "pc_antwerp_het_steen", caption: "Het Steen and the port, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697879/")!)],
        "marseille_notre_dame_de_la_garde": [Entry(file: "pc_marseille_notre_dame_de_la_garde", caption: "Notre-Dame de la Garde, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001698450/")!)],
        "marseille_chateau_d_if": [Entry(file: "pc_marseille_chateau_d_if", caption: "Château d'If, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001698443/")!)],
        "helsinki-cathedral": [Entry(file: "pc_helsinki-cathedral", caption: "Helsinki Cathedral, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697412/")!)],
        "budapest-buda-castle": [Entry(file: "pc_budapest-buda-castle", caption: "Royal Castle, Buda, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002710866/")!)],
        "hamburg_st_nicholas_church": [Entry(file: "pc_hamburg_st_nicholas_church", caption: "St. Nicholas Church (Nikolaikirche), photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660068/")!)],
        "campus_oxford_sheldonian_theatre": [Entry(file: "pc_campus_oxford_sheldonian_theatre", caption: "Sheldonian Theatre, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002708036/")!)],
        "campus_oxford_tom_tower": [Entry(file: "pc_campus_oxford_tom_tower", caption: "Tom Tower, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002708037/")!)],
        "campus_oxford_magdalen_tower": [Entry(file: "pc_campus_oxford_magdalen_tower", caption: "Magdalen Tower, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002708030/")!)],
        "campus_cambridge_kings_college_chapel": [Entry(file: "pc_campus_cambridge_kings_college_chapel", caption: "King's College, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696457/")!)],
        "campus_cambridge_bridge_of_sighs": [Entry(file: "pc_campus_cambridge_bridge_of_sighs", caption: "Bridge of Sighs, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696465/")!)],
        "campus_cambridge_senate_house": [Entry(file: "pc_campus_cambridge_senate_house", caption: "Caius College and Senate House, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696452/")!)],
        "campus_salamanca_escuelas_mayores": [Entry(file: "pc_campus_salamanca_escuelas_mayores", caption: "Facade of the University, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660783/")!)],
        "campus_salamanca_casa_conchas": [Entry(file: "pc_campus_salamanca_casa_conchas", caption: "Casa de las Conchas, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2017660778/")!)],
        "campus_durham_castle": [Entry(file: "pc_campus_durham_castle", caption: "Durham Castle, photochrom, ca. 1890-1900",
                       credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696727/")!)],
    ]

    private static let getty: [String: [Entry]] = [
        "rom_pantheon": [Entry(file: "getty_rom_pantheon", caption: "Roma - Pantheon esterno, about 1900",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1047R0")!)],
        "rom_castel_sant": [Entry(file: "getty_rom_castel_sant", caption: "Castel Sant'Angelo veduto dal fiume con barchetta, Roma, about 1880",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104KC7")!)],
        "cai_great_pyramid": [Entry(file: "getty_cai_great_pyramid", caption: "Grande pyramide de Chéops — Félix Bonfils, 1870s",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1092X4")!)],
        "cai_muhammad_ali": [Entry(file: "getty_cai_muhammad_ali", caption: "Mosque of Muhammad Ali, Cairo — Frank Mason Good, about 1870s",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108NRR")!)],
        "cai_al_azhar": [Entry(file: "getty_cai_al_azhar", caption: "Mosquee Al Azhar (Cour des Theologiens) — G. Lekegian, about 1870–1890",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104BTB")!)],
        "cai_mosque_madrasa_sultan_hassan": [Entry(file: "getty_cai_mosque_madrasa_sultan_hassan", caption: "The Mosque of Sultan Hassan, Cairo — Francis Frith, 1859–1860",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1090NJ")!)],
        "nap-04": [Entry(file: "getty_nap-04", caption: "Théâtre San Carlo. Naples — Giorgio Sommer, about 1870–1890",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/107KGW")!)],
        "nap-05": [Entry(file: "getty_nap-05", caption: "Church of San Martino, Naples — Giorgio Sommer, about 1865–1875",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104B9H")!)],
        "palace-of-westminster": [Entry(file: "getty_palace-of-westminster", caption: "Houses of Parliament — Henry W. Taunt, about 1886",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108YY4")!)],
        "st-pauls-cathedral": [Entry(file: "getty_st-pauls-cathedral", caption: "St. Paul's Cathedral — John Leighton, 1859",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108SMG")!)],
        "buckingham-palace": [Entry(file: "getty_buckingham-palace", caption: "Buckingham Palace — Frederic Jones, 1862–1868",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1072SW")!)],
        "ist_hagia_sophia": [Entry(file: "getty_ist_hagia_sophia", caption: "Sancta Sophia from the Hippodrome — James Robertson, 1853",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108ZQ6")!)],
        "ist_galata_tower": [Entry(file: "getty_ist_galata_tower", caption: "Tower of Galata, Constantinople — Abdullah Frères, 1858–1890",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104KMS")!)],
        "athens-parthenon": [Entry(file: "getty_athens-parthenon", caption: "Athens - The Parthenon, General View from the Northwest — Francis Bedford, May 31, 1862",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/109052")!)],
        "athens-agora": [Entry(file: "getty_athens-agora", caption: "Athens, Temple of Theseus — Francis Frith, about 1860",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108YNT")!)],
        "athens-zeus-temple": [Entry(file: "getty_athens-zeus-temple", caption: "Le temple de Zeus Olympien à Athènes — Frédéric Boissonnas, 1910",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108MVK")!)],
        "florence-uffizi": [Entry(file: "getty_florence-uffizi", caption: "Portici degli Uffizi costruiti sul disegno di Vasari — Giacomo Brogi, about 1867",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104KJ8")!)],
        "florence-palazzo-vecchio": [Entry(file: "getty_florence-palazzo-vecchio", caption: "Palazzo Vecchio, Florence — Fratelli Alinari, mid–late 19th century",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1044RE")!)],
        "venice-doges-palace": [Entry(file: "getty_venice-doges-palace", caption: "Doges' Palace, Venice — Giovanni Battista Brusa, about 1870–1880",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1048KM")!)],
        "venice-rialto-bridge": [Entry(file: "getty_venice-rialto-bridge", caption: "Rialto Bridge, Venice, about 1865–1880",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104KCF")!)],
        "venice-grand-canal": [Entry(file: "getty_venice-grand-canal", caption: "Venezia - Canal Grande da S. Mercuola — Giovanni Battista Brusa, about 1870–1880",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1048KH")!)],
        "venice-bridge-of-sighs": [Entry(file: "getty_venice-bridge-of-sighs", caption: "Bridge of Sighs, Venice, about 1865–1880",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104KCD")!)],
        "madrid-royal-palace": [Entry(file: "getty_madrid-royal-palace", caption: "The Royal Palace, Madrid — Francis Frith, about 1850–1865",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108YN6")!)],
        "mil_duomo": [Entry(file: "getty_mil_duomo", caption: "Milan Cathedral (Duomo di Milano), 1852",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/104H80")!)],
        "mil_galleria": [Entry(file: "getty_mil_galleria", caption: "Galleria Vittorio Emanuele, Milan — Deroche & Heyland, about 1877",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/1048KD")!)],
        "in_red_fort": [Entry(file: "getty_in_red_fort", caption: "The Red Fort at Delhi, 1850s–1890s",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/10A2BP")!)],
        "kyo_kinkaku_ji": [Entry(file: "getty_kyo_kinkaku_ji", caption: "Kinkaku-ji, 1850s–1890s",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/10A2K0")!)],
        "bkk_wat_arun": [Entry(file: "getty_bkk_wat_arun", caption: "Wat Arun, Bangkok — August Sachtler, about 1863–1871",
                       credit: "Getty Museum · CC0", link: URL(string: "https://www.getty.edu/art/collection/object/108PFN")!)],
    ]

    private static let worldPhotos: [String: [Entry]] = [
        "old-city-hall-toronto": [Entry(file: "wc_old-city-hall-toronto", caption: "Toronto City Hall (now Old City Hall), about 1910",
                       credit: "Toronto Public Library · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:City_Hall,_Toronto,_Canada_(1910)_-_(pcr-2198)_(5428287443).jpg")!)],
        "ca_chateau_frontenac": [Entry(file: "wc_ca_chateau_frontenac", caption: "Château Frontenac above Lower Town, Quebec City, about 1900",
                       credit: "BAnQ · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Ch%C3%A2teau_Frontenac_vers_ann%C3%A9es_1900.jpg")!)],
        "ca_citadelle_quebec": [Entry(file: "wc_ca_citadelle_quebec", caption: "Aerial view of the Citadelle of Québec, about 1900",
                       credit: "BAnQ · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Citadelle_de_Qu%C3%A9bec,_photo_W%C3%BCrtele.jpg")!)],
        "ca_funiculaire_quebec": [Entry(file: "wc_ca_funiculaire_quebec", caption: "Funicular below Château Frontenac, Quebec City, 1900",
                       credit: "Archives (Commons upload; holder unverified) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Chateau_Frontenac_-_Funiculaire_-_1900.jpg")!)],
        "ca_petit_champlain": [Entry(file: "wc_ca_petit_champlain", caption: "Rue Petit-Champlain, Quebec City, about 1900",
                       credit: "Livernois / Commons · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Rue_Petit-Champlain,_Livernois.jpg")!)],
        "tokyo-station": [Entry(file: "wc_tokyo-station", caption: "Tokyo Station, Marunouchi building, 1914",
                       credit: "Japanese railway history (1914 scan) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Tokyo_station_building_front_view_1914.jpg")!)],
        "kyo_fushimi_inari": [Entry(file: "wc_kyo_fushimi_inari", caption: "Torii gates at Fushimi Inari, Kyoto, about 1900",
                       credit: "Metropolitan Museum of Art · CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Fushimi_Inari_Taisha,_Kyoto,_Japan_MET_DP136206.jpg")!)],
        "kyo_kinkaku_ji": [Entry(file: "wc_kyo_kinkaku_ji", caption: "Kinkaku-ji garden, Kyoto, about 1900",
                       credit: "Wereldmuseum (Nationaal Museum van Wereldculturen) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Collectie_Wereldmuseum,_RV-A181-1-13,_Foto,_%27Kinkaku-ji,_de_Gouden_Paviljoen_Tempel_in_Kyoto%27,_maker_onbekend-unknown,_ca._1900.jpg")!)],
        "osaka-castle": [Entry(file: "wc_osaka-castle", caption: "Osaka Castle walls, about 1910",
                       credit: "Japan to-day (1910 book) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Osaka_Castle.jpg")!)],
        "osaka-dotonbori": [Entry(file: "wc_osaka-dotonbori", caption: "Dotonbori street, Osaka, 1910",
                       credit: "National Diet Library, Japan · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Dotonbori_Osaka_1910.jpg")!)],
        "osaka-shinsekai": [Entry(file: "wc_osaka-shinsekai", caption: "Original Tsutenkaku tower and Shinsekai, Osaka, about 1912",
                       credit: "Commons (early postcard) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Original_Tsutenkaku_and_Shinsekai_Luna_Park.jpg")!)],
        "pek_drum_tower": [Entry(file: "wc_pek_drum_tower", caption: "Drum Tower, Beijing, early 1900s",
                       credit: "Early postcard (Commons) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kou-Leou,_Le_Temple_du_Tambour,_Pekin.jpg")!)],
        "bkk_grand_palace": [Entry(file: "wc_bkk_grand_palace", caption: "Chakri Maha Prasat, Grand Palace, Bangkok, about 1900",
                       credit: "Commons (c.1900 print) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Chakri_Maha_Prasat_1900.jpg")!)],
        "bkk_wat_phra_kaew": [Entry(file: "wc_bkk_wat_phra_kaew", caption: "Wat Phra Kaew temple complex, Bangkok, about 1870",
                       credit: "Rijksmuseum · CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hoofdgebouw_van_het_tempelcomplex_van_Wat_Pra_Keo_(Tempel_van_de_Smaragdgroene_Boeddha)_in_Bangkok,_RP-F-F01197-AC.jpg")!)],
        "hanoi_temple_of_literature": [Entry(file: "wc_hanoi_temple_of_literature", caption: "Gate of the Temple of Literature, Hanoi, early 1900s",
                       credit: "Early postcard (Commons) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hano%C3%AF_-_Pagode_de_la_litt%C3%A9rature_-_Route_de_Sinh-Thu.jpg")!)],
        "hanoi_long_bien_bridge": [Entry(file: "wc_hanoi_long_bien_bridge", caption: "Long Biên (Paul Doumer) Bridge, Hanoi, 1915",
                       credit: "Commons (1915 photo) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:HanoiLongBienBridge.jpg")!)],
        "hanoi_one_pillar_pagoda": [Entry(file: "wc_hanoi_one_pillar_pagoda", caption: "One Pillar Pagoda, Hanoi, 1896",
                       credit: "Firmin-André Salles (Commons) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:One_Pillar_Pagoda,_Hanoi_(April_1896)_Firmin-Andr%C3%A9_Salles.jpg")!)],
        "hanoi_st_josephs_cathedral": [Entry(file: "wc_hanoi_st_josephs_cathedral", caption: "St. Joseph's Cathedral, Hanoi, early 1900s",
                       credit: "Early postcard (Commons) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hano%C3%AF_-_Cath%C3%A9drale,_sortie_de_la_Messe.jpg")!)],
        "hanoi_flag_tower": [Entry(file: "wc_hanoi_flag_tower", caption: "Flag Tower of Hanoi, about 1905",
                       credit: "Pierre Dieulefils postcard · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hano%C3%AF_-_Tour_de_l%27ancienne_citadelle.jpg")!)],
        "hanoi_sofitel_legend_metropole": [Entry(file: "wc_hanoi_sofitel_legend_metropole", caption: "Hôtel Métropole, Hanoi, early 1900s",
                       credit: "Early postcard (Commons) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hano%C3%AF_-_H%C3%B4tel_M%C3%A9tropole.jpg")!)],
        "hcmc-ben-thanh-market": [Entry(file: "wc_hcmc-ben-thanh-market", caption: "Bến Thành Market, Saigon, 1920s",
                       credit: "Musée du quai Branly · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Le_grand_march%C3%A9,_Sa%C3%AFgon_(PV0016257).jpg")!)],
        "mex_met_cathedral": [Entry(file: "wc_mex_met_cathedral", caption: "Metropolitan Cathedral and Zócalo, Mexico City, 1897",
                       credit: "Commons / Internet Archive · No restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cathedral,_City_of_Mexico._(15719792402).jpg")!)],
        "mex_bellas_artes": [Entry(file: "wc_mex_bellas_artes", caption: "Opera House (Teatro Nacional) under construction, Mexico City, about 1910",
                       credit: "Commons / Internet Archive · No restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Opera_House,_Mexico_City._(14848251970).jpg")!)],
        "casa-rosada": [Entry(file: "wc_casa-rosada", caption: "Casa Rosada, Buenos Aires, 1910",
                       credit: "Arcón de Buenos Aires · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Casa_Rosada_en_1910.jpg")!)],
        "teatro-colon": [Entry(file: "wc_teatro-colon", caption: "Teatro Colón, Buenos Aires, about 1908",
                       credit: "Archivo General de la Nación Argentina · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Teatro_Colon_(ca_1908,_AGN).jpg")!)],
        "rio-copacabana-palace": [Entry(file: "wc_rio-copacabana-palace", caption: "Copacabana Palace, Rio de Janeiro, 1923",
                       credit: "Commons (1923 photo) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Copacabana_Palace_day_view_1923.png")!)],
        "rio-teatro-municipal": [Entry(file: "wc_rio-teatro-municipal", caption: "Theatro Municipal, Rio de Janeiro, about 1905-09",
                       credit: "Fundação Biblioteca Nacional / Domínio Público · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Teatro_municipal_rio_1905.jpg")!)],
        "br_estacao_da_luz": [Entry(file: "wc_br_estacao_da_luz", caption: "Estação da Luz, São Paulo, about 1900",
                       credit: "Pinacoteca do Estado de São Paulo · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Guilherme_Gaensly_-_Esta%C3%A7%C3%A3o_da_Luz,_c._1900.jpg")!)],
        "havana-old-havana": [Entry(file: "wc_havana-old-havana", caption: "Street in Old Havana, about 1908",
                       credit: "Detroit Publishing Co. postcard · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Havana_Vieja.jpg")!)],
        "havana-el-capitolio": [Entry(file: "wc_havana-el-capitolio", caption: "El Capitolio inauguration, Havana, 1929",
                       credit: "Postcard scan (1929) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Havana_-_Capitol_inauguration.jpg")!)],
        "havana-malecon": [Entry(file: "wc_havana-malecon", caption: "Malecón and Morro Castle, Havana, 1902",
                       credit: "Detroit Publishing Co. postcard · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Havana_-_El_Malecon.jpg")!)],
        "havana-morro-castle": [Entry(file: "wc_havana-morro-castle", caption: "Morro Castle, Havana, 1914",
                       credit: "Detroit Publishing Co. postcard · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Habana_-_Castillo_del_Morro_(1914).jpg")!)],
    ]

    /// Building ID → its Cleveland Public Library photo
    private static let cleveland: [String: [Entry]] = [
        "cle-02": cpl(2861, "New Union Station (Terminal Tower), postcard, 1928"),
        "cle-03": cpl(8144, "Interior of the Arcade, 1896"),
        "cle-07": cpl(2863, "New West Side Market, postcard, ca. 1912"),
        "cle-08": cpl(1517, "Cleveland Trust Bank under construction, 1907"),
        "cle-14": cpl(2009, "Federal Building and Post Office, 1911"),
    ]

    /// A Library of Congress photo, credited to its collection and linked to its item page
    private static func loc(_ file: String, item: String, _ caption: String, collection: String) -> [Entry] {
        [Entry(file: "loc_chi_\(file)", caption: caption, credit: "\(collection), Library of Congress",
               link: URL(string: "https://www.loc.gov/item/\(item)/")!)]
    }

    /// Building ID → its Library of Congress photo (landmarks the Nov 2026 batch missed, and a Merchandise
    /// Mart photo with clearer rights than its old one). Chicago Public Library grants no permission
    /// (Copyright Undetermined), so these come from the Library of Congress instead; each is public
    /// domain by date or federal authorship, or marked "No known restrictions on publication" (2026-12-14).
    private static let chicago: [String: [Entry]] = [
        "chi-09": loc("merchandise_mart", item: "2018649178", "Merchandise Mart from the river level, stereograph, 1933",
                      collection: "Keystone View Company stereograph"),
        "chi-11": loc("board_of_trade", item: "2018649187", "Board of Trade Building from LaSalle Street, stereograph, 1933",
                      collection: "Keystone View Company stereograph"),
        "chi-13": loc("crown_hall", item: "2020714528", "S.R. Crown Hall, ca. 1956",
                      collection: "Balthazar Korab Collection"),
    ]

    static let reutherCredit = "Walter P. Reuther Library, Archives of Labor and Urban Affairs, Wayne State University"

    /// A Reuther Library photo, linked to its own page on wayne.contentdm.oclc.org
    private static func reuther(_ id: String, collection: String, record: Int, _ caption: String) -> [Entry] {
        [Entry(file: "rl_\(id)", caption: caption, credit: reutherCredit,
               link: URL(string: "https://wayne.contentdm.oclc.org/digital/collection/\(collection)/id/\(record)")!)]
    }

    /// Wayne State building ID → its permitted photo
    private static let wayneState: [String: [Entry]] = [
        "campus_wayne_old_main": reuther("26188", collection: "wsu-buildings", record: 1127,
                                         "Old Main, Wayne State University, circa 1950s"),
    ]

    /// Building ID → its approved Detroit Public Library photo
    private static let detroit: [String: [Entry]] = [
        "detroit_first_national": dpl("bh010122", node: 47566, "First National Bank building during construction"),
        "detroit_packard_plant": dpl("na044496", node: 18666, "Packard Motor Car Company factory", credit: dplAutomotiveCredit),
        "detroit_book_tower": dpl("bh009902", node: 47350, "Book Building and Tower, June 1927"),
        "detroit_guardian": dpl("bh009962", node: 47408, "Union Trust Building (now the Guardian Building), September 17, 1928"),
        "detroit_michigan_central": dpl("EB02f233", node: 77554, "Michigan Central Station"),
        "detroit_fisher_building": dpl("bh017707", node: 54583, "Fisher Building, 1928"),
        "detroit_fox_theatre": dpl("bh007290", node: 46597, "Fox Theatre"),
        "detroit_penobscot": dpl("bh009274", node: 46993, "Penobscot Building"),
        "detroit_dia": dpl("bh023971", node: 60164, "Detroit Institute of Arts"),
        "detroit_cadillac_place": dpl("bh007538", node: 46788, "General Motors Building"),
        "detroit_masonic_temple": dpl("MR0530", node: 63402, "Masonic Temple, ca. 1928"),
        "detroit_david_stott": dpl("bh009956", node: 47402, "David Stott Building"),
        "detroit_david_whitney": dpl("bh009960", node: 47406, "David Whitney Building, 1928"),
        "detroit_book_cadillac": dpl("bh010868", node: 48260, "Book-Cadillac Hotel"),
        "detroit_buhl_building": dpl("bh028598", node: 61845, "Buhl Building, December 8, 1928"),
        "detroit_vinton": dpl("bh010452", node: 47850, "Vinton Building, 1921"),
        "detroit_cadillac_tower": dpl("bh019583", node: 56185, "Cadillac Tower, 1957"),
        "detroit_fort_shelby": dpl("bh000509", node: 40774, "Hotel Fort Shelby"),
        "detroit_united_artists": dpl("bh029791", node: 126928, "United Artists Building and Theatre, October 1, 1940"),
        "detroit_fillmore": dpl("bh007544", node: 46794, "Entrance to the State Theatre (now The Fillmore)"),
        "detroit_wright_kay": dpl("DPA3368", node: 69218, "Wright, Kay & Co., October 1892"),
        "detroit_dpl_main": dpl("EB02f192", node: 77513, "Woodward entrance of the Detroit Public Library"),
    ]

    // BEGIN morePhotos (generated by the 2026-11-22 photo batches; edit the manifests, not this block)
    /// Building ID → old photos found in Nov 2026 on Wikimedia Commons and loc.gov (public domain, CC0, CC BY/BY-SA or no known restrictions)
    private static let morePhotos: [String: [Entry]] = [
        "antwerp_boerentoren": [Entry(file: "ma_antwerp_boerentoren", caption: "Boerentoren, Antwerp, 1930s postcard", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Boerentoren_Antwerpen_briefkaart.jpg")!)],
        "antwerp_central_station": [Entry(file: "ma_antwerp_central_station", caption: "Antwerp-Central Station, postcard, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Antwerpen_Centraal_station_1911.jpg")!)],
        "antwerp_st_pauls_church": [Entry(file: "ma_antwerp_st_pauls_church", caption: "St. Paul's Church, Antwerp, photochrom, ca. 1890", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Calvary,_St._Paul%27s_Church,_Antwerp,_Belgium_WDL4147.png")!)],
        "at_mirabell_palace": [Entry(file: "ma_at_mirabell_palace", caption: "Mirabell Palace, Salzburg, postcard, 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:19050128_salzburg_schloss_mirabell.jpg")!)],
        "at_salzburg_cathedral": [Entry(file: "ma_at_salzburg_cathedral", caption: "Salzburg Cathedral and Residenz, albumen print, ca. 1860", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/94512615/")!)],
        "athens-panathenaic": [Entry(file: "ma_athens-panathenaic", caption: "Panathenaic Stadium, Athens, ca. 1914", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2002715552/")!)],
        "atl-05": [Entry(file: "ma_atl-05", caption: "Flatiron (English-American) Building, Atlanta, 1921", credit: "Collier's · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Collier%27s_1921_Georgia_-_Atlanta_(Flatiron_Building).jpg")!)],
        "atx-01": [Entry(file: "ma_atx-01", caption: "Texas State Capitol, Austin, postcard, 1908", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025675656/")!)],
        "au_brisbane_city_hall": [Entry(file: "ma_au_brisbane_city_hall", caption: "Brisbane City Hall, Adelaide Street, 1930", credit: "Queensland State Archives · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Brisbane_City_Hall,_Adelaide_Street,_Brisbane,_February_1930.jpg")!)],
        "auh_qasr_al_hosn": [Entry(file: "ma_auh_qasr_al_hosn-2", caption: "Qasr Al Hosn, Abu Dhabi, ca. 1960s", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2021669976/")!), Entry(file: "ma_auh_qasr_al_hosn", caption: "Qasr Al Hosn, Abu Dhabi, 1904", credit: "Hermann Burchardt · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Qasr_Al_Hosn.jpg")!)],
        "baltimore_bromo_seltzer_tower": [Entry(file: "ma_baltimore_bromo_seltzer_tower", caption: "Bromo-Seltzer Tower, ca. 1920", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Bromo-Seltzer_Tower,_c._1920.png")!)],
        "baltimore_city_hall": [Entry(file: "ma_baltimore_city_hall", caption: "Baltimore City Hall, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016807589/")!)],
        "baltimore_fort_mchenry": [Entry(file: "ma_baltimore_fort_mchenry", caption: "Fort McHenry, Baltimore, lithograph, 1861", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Fort_McHenry,_Baltimore,_Md_LCCN2003656652.jpg")!)],
        "baltimore_george_peabody_library": [Entry(file: "ma_baltimore_george_peabody_library", caption: "George Peabody Library (Peabody Institute library hall), Baltimore, ca. 1880", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2014647611/")!)],
        "baltimore_washington_monument": [Entry(file: "ma_baltimore_washington_monument", caption: "Washington Monument, Baltimore, engraving, 1860", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Washington_Monument,_Baltimore_1860.jpg")!)],
        "basilica-cathedral-lima": [Entry(file: "ma_basilica-cathedral-lima", caption: "Cathedral of Lima, 1868", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2006679717/")!)],
        "bcn_casa_batllo": [Entry(file: "ma_bcn_casa_batllo", caption: "Casa Batlló, Barcelona, 1906", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Casa_Batll%C3%B3_(1906).jpg")!)],
        "bcn_casa_mila": [Entry(file: "ma_bcn_casa_mila", caption: "Casa Milà under construction, Barcelona, ca. 1908-10", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Casa_Mil%C3%A0_obras.jpg")!)],
        "bcn_sagrada_familia": [Entry(file: "ma_bcn_sagrada_familia", caption: "Sagrada Família, Barcelona, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:El_Temple_Expiatori_de_la_Sagrada_Fam%C3%ADlia_de_Barcelona_(AFCEC_AGUIRRE_X_308).jpeg")!)],
        "bd_lalbagh_fort": [Entry(file: "ma_bd_lalbagh_fort", caption: "Lalbagh Fort, Dhaka, south entrance, 1875", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Lalbagh_Fort,_south_entrance,_south_view_Dhaka_1875.jpg")!)],
        "ber_shell_haus": [Entry(file: "ma_ber_shell_haus", caption: "Shell-Haus, Berlin, May 1934", credit: "Willy Pragher, Staatsarchiv Freiburg · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Berlin-_Shell_Haus;_quer;_mit_Autobus_-_LABW_-_Staatsarchiv_Freiburg_W_134_Nr._001564.jpeg")!), Entry(file: "ma_ber_shell_haus-2", caption: "Shell-Haus, Berlin, 1930s", credit: "Willy Pragher, Staatsarchiv Freiburg · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Berlin,_Shell-Haus_-_LABW_-_Staatsarchiv_Freiburg_W_134_Nr._001558.jpg")!)],
        "blr-02": [Entry(file: "ma_blr-02", caption: "Maharaja's Palace, Bangalore, ca. 1918 postcard", credit: "TuckDB Postcards · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Maharaja%27s_Palace,_Bangalore.jpg")!)],
        "bogota-la-candelaria": [Entry(file: "ma_bogota-la-candelaria", caption: "La Candelaria, Bogotá, 1886", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Calle_sin_identificar_1_-_Bogota.jpg")!)],
        "bom_cst": [Entry(file: "ma_bom_cst", caption: "Chhatrapati Shivaji Terminus, Mumbai, 1904", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Victoria_Terminus_1904.jpg")!)],
        "bom_elphinstone": [Entry(file: "ma_bom_elphinstone", caption: "Elphinstone College, Bombay, ca. 1899 postcard", credit: "Paper Jewels · CC BY-SA 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Elphinstone_College_Postcard.jpg")!)],
        "bom_rajabai": [Entry(file: "ma_bom_rajabai", caption: "Rajabai Clock Tower, Bombay, ca. 1903 postcard", credit: "Clifton & Co. · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Rajabai-tower_0.jpg")!)],
        "bos-02": [Entry(file: "ma_bos-02", caption: "Custom House Tower, Boston, 1914", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016814167/")!)],
        "bos-04": [Entry(file: "ma_bos-04", caption: "Old State House, Boston, ca. 1890", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016801203/")!)],
        "bos-06": [Entry(file: "ma_bos-06", caption: "Trinity Church, Boston, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016799484/")!)],
        "bos-12": [Entry(file: "ma_bos-12", caption: "Massachusetts State House, Boston, ca. 1905", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/92508398/")!)],
        "bos-14": [Entry(file: "ma_bos-14", caption: "Faneuil Hall, Boston, ca. 1890", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016801204/")!)],
        "br_theatre_municipal": [Entry(file: "ma_br_theatre_municipal", caption: "Theatro Municipal, São Paulo, ca. 1910", credit: "Guilherme Gaensly / Museu Paulista · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Guilherme_Gaensly_-_S%C3%A3o_Paulo._Theatro_Municipal,_Acervo_do_Museu_Paulista_da_USP.jpg")!)],
        "brussels-cinquantenaire": [Entry(file: "ma_brussels-cinquantenaire", caption: "Cinquantenaire Arcade, Brussels, early 20th century postcard", credit: "KU Leuven Libraries · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Bruxelles._Arcade_Monumentale_du_Cinquantenaire_(04),_GP120406.jpg")!), Entry(file: "ma_brussels-cinquantenaire-2", caption: "Cinquantenaire Arcade, Brussels, 1928 postcard", credit: "KU Leuven Libraries · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Bruxelles._Arcade_du_Cinquantenaire_-_Brussels._Fifty_Jubile%27s_Arcade_(02),_GP021139.jpg")!)],
        "budapest-chain-bridge": [Entry(file: "ma_budapest-chain-bridge", caption: "Széchenyi Chain Bridge, Budapest, postcard, 1906", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:19060215_budapest_kettenbrucke.jpg")!)],
        "budapest-fishermans-bastion": [Entry(file: "ma_budapest-fishermans-bastion", caption: "Fisherman's Bastion, Budapest, 1905", credit: "Brück & Sohn Kunstverlag · CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:06674-Budapest-1905-Fischerbastei_mit_St._Stephanskirche-Br%C3%BCck_%26_Sohn_Kunstverlag.jpg")!)],
        "budapest-parliament": [Entry(file: "ma_budapest-parliament", caption: "Hungarian Parliament Building, Budapest, 1912", credit: "Brück & Sohn Kunstverlag · CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:14207-Budapest-1912-Parlament_mit_Stra%C3%9Fenbahn-Br%C3%BCck_%26_Sohn_Kunstverlag.jpg")!)],
        "budapest-st-stephens": [Entry(file: "ma_budapest-st-stephens", caption: "St. Stephen's Basilica, Budapest, 1908", credit: "Brück & Sohn Kunstverlag · CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:09486-Budapest-1908-St._Istvan_-_Basilika-Br%C3%BCck_%26_Sohn_Kunstverlag.jpg")!)],
        "buf_albright_knox": [Entry(file: "ma_buf_albright_knox", caption: "Albright Art Gallery, Buffalo, 1913", credit: "CC BY 2.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Albright_Art_Gallery_1913.jpg")!)],
        "buf_grain_elevators": [Entry(file: "ma_buf_grain_elevators", caption: "Concrete-Central Elevator, Buffalo, 1919", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2007661134/")!)],
        "ca_plains_of_abraham": [Entry(file: "ma_ca_plains_of_abraham", caption: "Plains of Abraham, Quebec City, ca. 1898", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Where_Wolfe_died,_Plains_of_Abraham,_Quebec_City,_QC,_about_1898.jpg")!)],
        "cai_bab_zuwayla": [Entry(file: "ma_cai_bab_zuwayla", caption: "Bab Zuwayla (Gate of the Metwaleys), Cairo, lithograph after David Roberts, 1846", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2002718707/")!)],
        "campus_asu_old_main": [Entry(file: "ma_campus_asu_old_main", caption: "Old Main, Tempe Normal School, ca. 1890s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Arizona_State_University_Old_Main_circa_1890.jpg")!)],
        "campus_auburn_samford_hall": [Entry(file: "ma_campus_auburn_samford_hall", caption: "Samford Hall, Auburn University, 1897", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:1890s_Samford_Hall_Auburn_Alabama.jpg")!)],
        "campus_bc_st_marys_hall": [Entry(file: "ma_campus_bc_st_marys_hall", caption: "Boston College from the air, St. Mary's Hall at left, 1923", credit: "Arthur Galaid · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Aerial_photograph_of_Boston_College_in_1923_by_Arthur_Galaid.jpg")!)],
        "campus_berkeley_greek_theatre": [Entry(file: "ma_campus_berkeley_greek_theatre", caption: "Hearst Greek Theatre, University of California, Berkeley, postcard, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Greek_Amphitheatre.jpg")!)],
        "campus_brown_john_hay_library": [Entry(file: "ma_campus_brown_john_hay_library", caption: "John Hay Library, Brown University, ca. 1920", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:John_Hay_Library,_1920.jpg")!)],
        "campus_brown_sayles_hall": [Entry(file: "ma_campus_brown_sayles_hall", caption: "Sayles Hall, Brown University, ca. 1894", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Brown_University%E2%80%94Sayles_Memorial_Hall.jpg")!)],
        "campus_brown_university_hall": [Entry(file: "ma_campus_brown_university_hall", caption: "University Hall, Brown University, 1894", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Brown_University%E2%80%94University_Hall.jpg")!)],
        "campus_caltech_bridge_lab": [Entry(file: "ma_campus_caltech_bridge_lab", caption: "Norman Bridge Laboratory of Physics, 1922", credit: "The Big T, Caltech yearbook · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Bridge_Laboratory_1922a.png")!)],
        "campus_caltech_kerckhoff_labs": [Entry(file: "ma_campus_caltech_kerckhoff_labs", caption: "Kerckhoff Laboratories, 1930", credit: "The Big T, Caltech yearbook · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kerckhoff_Laboratory_1930.png")!)],
        "campus_cambridge_mathematical_bridge": [Entry(file: "ma_campus_cambridge_mathematical_bridge", caption: "Mathematical Bridge, University of Cambridge, ca. 1870", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cambridge_University,_Mathematical_Bridge,_Queen%27s_College.jpg")!)],
        "campus_cambridge_wren_library": [Entry(file: "ma_campus_cambridge_wren_library-b", caption: "Wren Library, Trinity College, ca. 1865", credit: "Cornell University Library · No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cambridge._Trinity_College,_Wren_Library_(3611677808).jpg")!)],
        "campus_clemson_fort_hill": [Entry(file: "ma_campus_clemson_fort_hill", caption: "Fort Hill, Clemson University, 1960", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:EAST_FRONT_-_Fort_Hill,_Clemson_University_Campus,_Clemson,_Pickens_County,_SC_HABS_SC,39-CLEM,1-1.tif")!)],
        "campus_clemson_tillman_hall": [Entry(file: "ma_campus_clemson_tillman_hall", caption: "Main Building (now Tillman Hall), Clemson College, 1896", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Tillman_Hall_1896.png")!)],
        "campus_coimbra_joanina_library": [Entry(file: "ma_campus_coimbra_joanina_library", caption: "Biblioteca Joanina, University of Coimbra, 1875", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Biblioteca_Joanina,_1875_(J._L%C3%A9vy_%26_Cie).png")!)],
        "campus_coimbra_old_cathedral": [Entry(file: "ma_campus_coimbra_old_cathedral", caption: "Old Cathedral of Coimbra, University of Coimbra, illustration, 1899", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:S%C3%A9_Velha_de_Coimbra_-_Hist%C3%B3ria_de_Portugal,_popular_e_ilustrada.png")!)],
        "campus_coimbra_porta_ferrea": [Entry(file: "ma_campus_coimbra_porta_ferrea", caption: "Porta Férrea, University of Coimbra, postcard, ca. 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Coimbra_l%E2%80%99universite_entree_principale.jpg")!)],
        "campus_colostate_ammons_hall": [Entry(file: "ma_campus_colostate_ammons_hall", caption: "Ammons Hall, Colorado State University, ca. 1922", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Ammons_Hall_(UHPC_2596).jpg")!)],
        "campus_columbia_low_library": [Entry(file: "ma_campus_columbia_low_library", caption: "Low Memorial Library, Columbia University, ca. 1910", credit: "Library of Congress, Bain News Service", link: URL(string: "https://www.loc.gov/item/2014692431/")!)],
        "campus_cornell_bailey_hall": [Entry(file: "ma_campus_cornell_bailey_hall", caption: "Bailey Hall, Cornell University, ca. 1915", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cornell_University_-_Bailey_Hall,_College_of_Agriculture.jpg")!)],
        "campus_cornell_morrill_hall": [Entry(file: "ma_campus_cornell_morrill_hall", caption: "Morrill Hall, Cornell University, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cornell---Morrill-Hall-b.jpg")!)],
        "campus_cornell_uris_library": [Entry(file: "ma_campus_cornell_uris_library", caption: "Uris Library, Cornell University, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cornell_-_Uris_Library_(1900).jpg")!)],
        "campus_cornell_willard_straight_hall": [Entry(file: "ma_campus_cornell_willard_straight_hall", caption: "Willard Straight Hall, Cornell University, ca. 1936", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cornell_-_Willard_Straight_Hall_1936.jpg")!)],
        "campus_cuboulder_folsom_field": [Entry(file: "ma_campus_cuboulder_folsom_field", caption: "University of Colorado stadium (Folsom Field), postcard, ca. 1924", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Folsom_Field_color_postcard_circa_1924.jpg")!)],
        "campus_duke_wallace_wade": [Entry(file: "ma_campus_duke_wallace_wade", caption: "Wallace Wade Stadium, Duke University, postcard, 1932", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Stadium,_Duke_University,_Durham,_N.C._Gymnasium_in_Background.jpg")!)],
        "campus_durham_cosins_library": [Entry(file: "ma_campus_durham_cosins_library", caption: "An examination in Cosin's Library, Durham, 1842", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:ExamInCosin.jpg")!)],
        "campus_edinburgh_new_college": [Entry(file: "ma_campus_edinburgh_new_college", caption: "New College, University of Edinburgh, engraving, 1855", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:STEVENSON(1855)_p302_FREE_HIGH_CHURCH_AND_NEW_COLLEGE.jpg")!)],
        "campus_edinburgh_teviot_row_house": [Entry(file: "ma_campus_edinburgh_teviot_row_house", caption: "Teviot Row House, pen drawing by Sydney Mitchell, ca. 1888", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Teviot_Row_House,_Edinburgh,_pen_drawing,_c1888.jpg")!)],
        "campus_emu_sherzer_hall": [Entry(file: "ma_campus_emu_sherzer_hall", caption: "Sherzer Hall, Eastern Michigan University, ca. 1907", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Science_Building_M.S.N.C.,_1907_postcard.jpg")!)],
        "campus_emu_starkweather_hall": [Entry(file: "ma_campus_emu_starkweather_hall", caption: "Starkweather Hall, Ypsilanti, ca. 1900", credit: "Detroit Publishing Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Detroit_Publishing_Company_-_Starkweather_Hall.jpg")!)],
        "campus_gatech_tech_tower": [Entry(file: "ma_campus_gatech_tech_tower", caption: "Academic Building (Tech Tower), Georgia School of Technology, 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Academic_Building_and_Carnegie_Library,_Georgia_School_of_Technology.jpg")!)],
        "campus_georgetown_healy_hall": [Entry(file: "ma_campus_georgetown_healy_hall", caption: "Healy Hall, Georgetown University, 1901", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Healy_Hall_circa_1900_with_students_playing_on_the_athletic_field.jpg")!)],
        "campus_georgetown_observatory": [Entry(file: "ma_campus_georgetown_observatory", caption: "Georgetown University Astronomical Observatory, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016809272/")!)],
        "campus_georgetown_old_north": [Entry(file: "ma_campus_georgetown_old_north", caption: "Georgetown College with Old North at right, engraving, 1829", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Georgetown_1829.jpg")!), Entry(file: "ma_georgetown_college_1829", caption: "Georgetown College, engraving, 1829", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Georgetown_1829.jpg")!)],
        "campus_harvard_massachusetts_hall": [Entry(file: "ma_campus_harvard_massachusetts_hall", caption: "Massachusetts Hall, Harvard University, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016800233/")!)],
        "campus_harvard_memorial_hall": [Entry(file: "ma_campus_harvard_memorial_hall", caption: "Memorial Hall, Harvard University, ca. 1879", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:AmCyc_Harvard_University_-_Memorial_Hall.jpg")!)],
        "campus_harvard_sever_hall": [Entry(file: "ma_campus_harvard_sever_hall", caption: "Sever Hall, Harvard University, ca. 1889", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Sever_Hall,_circa_1889.jpg")!)],
        "campus_harvard_university_hall": [Entry(file: "ma_campus_harvard_university_hall", caption: "University Hall, Harvard University, 1869", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:University_Hall_(Harvard_University)_-_west_facade,_1869.jpg")!)],
        "campus_harvard_widener_library": [Entry(file: "ma_campus_harvard_widener_library", caption: "Widener Library, Harvard University, ca. 1914", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016814160/")!)],
        "campus_iastate_campanile": [Entry(file: "ma_campus_iastate_campanile", caption: "Campanile, Iowa State College, ca. 1900s postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2024687813/")!)],
        "campus_iastate_morrill_hall": [Entry(file: "ma_campus_iastate_morrill_hall", caption: "Morrill Hall, Iowa State College, 1908", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Morrill_Hall_(exterior),_Iowa_State_College,_Ames,_Iowa_LCCN2004678743.jpg")!)],
        "campus_illinois_altgeld_hall": [Entry(file: "ma_campus_illinois_altgeld_hall-2", caption: "Altgeld Hall, University of Illinois Urbana-Champaign, 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:PSM_V67_D761_University_of_illinois_library_building.png")!)],
        "campus_kcl_kings_building": [Entry(file: "ma_campus_kcl_kings_building", caption: "King's College London, King's Building, engraving, 19th century", credit: "Wellcome Collection · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:King%27s_College,_Strand,_London._Engraving_by_J._C._Carter._Wellcome_V0013842.jpg")!)],
        "campus_kcl_somerset_house": [Entry(file: "ma_campus_kcl_somerset_house", caption: "Somerset House, King's College London, print, 1810", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Microcosm_of_London_Plate_073_-_Somerset_House_edited.jpg")!)],
        "campus_kstate_anderson_hall": [Entry(file: "ma_campus_kstate_anderson_hall", caption: "Anderson Hall, Kansas State University, 1912", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Anderson_Hall_1912.jpg")!)],
        "campus_ku_spooner_hall": [Entry(file: "ma_campus_ku_spooner_hall", caption: "Spooner Library, University of Kansas, 1894", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Spooner_Library,_University_of_Kansas,_Lawrence,_Kan._LCCN2014647643.jpg")!)],
        "campus_ku_strong_hall": [Entry(file: "ma_campus_ku_strong_hall", caption: "Strong Hall, University of Kansas, 1918", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:StrongHall1918.jpg")!)],
        "campus_kuleuven_arenberg_castle": [Entry(file: "ma_kuleuven_arenberg_castle_1621", caption: "Arenberg Castle and Saint Lambert Church, Heverlee, painting by Jan Wildens, ca. 1621", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Jan_Wildens_-_Saint_Lambert_Church_and_Arenberg_Castle_in_Heverlee.jpg")!)],
        "campus_mcgill_arts_building": [Entry(file: "ma_campus_mcgill_arts_building", caption: "Arts Building, McGill University, ca. 1875", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Arts_Building,_McGill_College,_Montreal,_QC,_about_1875.jpg")!)],
        "campus_mcgill_redpath_hall": [Entry(file: "ma_campus_mcgill_redpath_hall", caption: "Redpath Hall, McGill University, ca. 1893", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Peter_Redpath_Library,_McGill_University,_Montreal,_QC,_1893.jpg")!)],
        "campus_mcgill_redpath_museum": [Entry(file: "ma_campus_mcgill_redpath_museum", caption: "Redpath Museum (right) and Redpath Library, McGill University, Montreal, photochrom, ca. 1901", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2017659150/")!)],
        "campus_mizzou_columns": [Entry(file: "ma_campus_mizzou_columns", caption: "The Columns, University of Missouri, postcard, ca. 1930", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Historic_columns,_Missouri_University,_Columbia,_Mo_(69653).jpg")!)],
        "campus_mizzou_jesse_hall": [Entry(file: "ma_campus_mizzou_jesse_hall", caption: "Jesse Hall, University of Missouri, postcard, ca. 1930", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Jesse_Hall,_Missouri_University,_Columbia,_Mo_(67656).jpg")!)],
        "campus_msstate_montgomery_hall": [Entry(file: "ma_campus_msstate_montgomery_hall", caption: "Montgomery Hall, Mississippi State University, early 20th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Montgomery_Hall_Starkville.jpg")!)],
        "campus_northwestern_university_hall": [Entry(file: "ma_campus_northwestern_university_hall", caption: "University Hall, Northwestern University, 1877", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:NU_University_Hall_1877.jpg")!)],
        "campus_ohiostate_ohio_stadium": [Entry(file: "ma_campus_ohiostate_ohio_stadium", caption: "Ohio Stadium, Ohio State University, postcard, ca. 1930s-40s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Stadium,_Ohio_State_University._Columbus._Ohio_(73703).jpg")!)],
        "campus_ohiostate_thompson_library": [Entry(file: "ma_campus_ohiostate_thompson_library", caption: "Ohio State University Library (now Thompson Library), ca. 1915", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2014650184/")!)],
        "campus_okstate_old_central": [Entry(file: "ma_campus_okstate_old_central", caption: "Old Central, Oklahoma A&M College, ca. 1900s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Old_Central.jpg")!)],
        "campus_olemiss_lyceum": [Entry(file: "ma_campus_olemiss_lyceum", caption: "The Lyceum, University of Mississippi, 1861", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:1861_Lyceum.jpg")!)],
        "campus_oxford_clarendon_building": [Entry(file: "ma_campus_oxford_clarendon_building", caption: "Clarendon Building, University of Oxford, 1901", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Clarendon_Buildings,_Oxford_(O54955).jpg")!)],
        "campus_oxford_divinity_school": [Entry(file: "ma_campus_oxford_divinity_school", caption: "Divinity School, University of Oxford, 1893", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Oxford_men_and_their_colleges_-_Divinity_School.png")!)],
        "campus_oxford_radcliffe_camera": [Entry(file: "ma_campus_oxford_radcliffe_camera", caption: "Radcliffe Camera, University of Oxford, 1892", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Radcliff_Library,_or_%27Camera%27,_Oxford_(O54925).jpg")!)],
        "campus_penn_college_hall": [Entry(file: "ma_campus_penn_college_hall", caption: "College Hall, University of Pennsylvania, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016809898/")!)],
        "campus_penn_fisher_fine_arts_library": [Entry(file: "ma_campus_penn_fisher_fine_arts_library", caption: "University of Pennsylvania Library (now Fisher Fine Arts Library), ca. 1904", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016799744/")!)],
        "campus_penn_houston_hall": [Entry(file: "ma_campus_penn_houston_hall", caption: "Houston Hall, University of Pennsylvania, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Houston_Hall,_University_of_Pennsylvania,_Philadelphia,_PA.jpg")!)],
        "campus_pitt_cathedral_of_learning": [Entry(file: "ma_campus_pitt_cathedral_of_learning", caption: "Cathedral of Learning, Pittsburgh, ca. 1930s", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2019677506/")!)],
        "campus_pitt_thaw_hall": [Entry(file: "ma_campus_pitt_thaw_hall", caption: "Thaw Hall, University of Pittsburgh, ca. 1900s", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2016815042/")!)],
        "campus_princeton_alexander_hall": [Entry(file: "ma_campus_princeton_alexander_hall", caption: "Alexander Hall seen through the arch of Blair Hall, Princeton University, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016803354/")!)],
        "campus_princeton_nassau_hall": [Entry(file: "ma_campus_princeton_nassau_hall", caption: "Nassau Hall, Princeton University, ca. 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Nassau_Hall,_Princeton_University-LCCN2008679655.jpg")!)],
        "campus_purdue_memorial_union": [Entry(file: "ma_campus_purdue_memorial_union", caption: "Memorial Union Building, Purdue University, postcard, ca. 1940s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Memorial_Union_Building,_Purdue_University,_West_Lafayette,_Indiana_(77509).jpg")!)],
        "campus_rutgers_kirkpatrick_chapel": [Entry(file: "ma_campus_rutgers_kirkpatrick_chapel", caption: "Kirkpatrick Chapel when it held the library, 1890s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kirkpatrick_Chapel_Library_Rutgers_c1890s.jpg")!)],
        "campus_rutgers_winants_hall": [Entry(file: "ma_campus_rutgers_winants_hall", caption: "Winants Hall, Rutgers University–New Brunswick, postcard, 1901", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Winants_Hall_c1901_Queen%27s_Campus_Rutgers_College_New_Brunswick_NJ.jpg")!)],
        "campus_salamanca_clerecia": [Entry(file: "ma_campus_salamanca_clerecia", caption: "The street up to La Clerecía, Salamanca, 1880–1926", credit: "Joaquim Morelló, AFCEC · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Carrer_de_Salamanca_amb_la_fa%C3%A7ana_de_La_Clerec%C3%ADa_al_fons.jpeg")!)],
        "campus_salamanca_fonseca": [Entry(file: "ma_campus_salamanca_fonseca", caption: "Colegio del Arzobispo Fonseca, University of Salamanca, 1892", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:091_Salamanca_-_Hof_im_Colegio_de_Nobles_Irlandeses.jpg")!)],
        "campus_smu_dallas_hall": [Entry(file: "ma_campus_smu_dallas_hall", caption: "Dallas Hall, Southern Methodist University, 1921", credit: "SMU Central University Libraries · No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Dallas_Hall_on_Southern_Methodist_University_Campus,_Dallas_(23151013129).jpg")!)],
        "campus_smu_hyer_hall": [Entry(file: "ma_campus_smu_hyer_hall", caption: "Hyer Hall, Southern Methodist University, ca. 1927", credit: "SMU Central University Libraries · No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Title-_Hyer_Hall_(15456705166).jpg")!)],
        "campus_smu_mcfarlin_auditorium": [Entry(file: "ma_campus_smu_mcfarlin_auditorium", caption: "McFarlin Memorial Auditorium, ca. 1927", credit: "SMU Central University Libraries · No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:McFarlin_Auditorium_(15479736955).jpg")!)],
        "campus_sorbonne_chapel": [Entry(file: "ma_campus_sorbonne_chapel", caption: "Facade of the Sorbonne Chapel, engraving, ca. 1752–1756", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Elevation_chapelle_sorbonne.png")!), Entry(file: "ma_sorbonne_chapel_1752", caption: "Sorbonne Chapel, Paris, elevation from Blondel's Architecture Françoise, 1752 to 1756", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Elevation_chapelle_sorbonne.png")!)],
        "campus_sorbonne_faculty_of_law": [Entry(file: "ma_campus_sorbonne_faculty_of_law", caption: "Faculty of Law of Paris, University of Paris (Sorbonne), 1897", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cl%C3%A9ment_Maurice_Paris_en_plein_air,_BUC,_1897,180_L%27%C3%89cole_de_Droit.jpg")!)],
        "campus_sorbonne_sorbonne_building": [Entry(file: "ma_campus_sorbonne_sorbonne_building", caption: "The Sorbonne, University of Paris (Sorbonne), 1908", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:PSM_V72_D014_The_sorbonne_paris.png")!)],
        "campus_southerncal_widney_alumni_house": [Entry(file: "ma_campus_southerncal_widney_alumni_house", caption: "Widney Alumni House, University of Southern California, 1915", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Widney_1915.jpg")!)],
        "campus_st_andrews_st_salvators_chapel": [Entry(file: "ma_campus_st_andrews_st_salvators_chapel", caption: "St Salvator's Chapel, University of St Andrews, ca. 1856", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:St._Salvator%27s_Chapel_at_St._Andrew%27s_by_Thomas_Keith.jpg")!)],
        "campus_stanford_main_quad": [Entry(file: "ma_campus_stanford_main_quad", caption: "Main Quad, Stanford University, 1891", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:1891_Stanford.jpg")!)],
        "campus_stanford_memorial_church": [Entry(file: "ma_campus_stanford_memorial_church", caption: "Stanford Memorial Church, Stanford University, 1906", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Stanford_Memorial_Church,_1903.jpg")!)],
        "campus_syracuse_crouse_college": [Entry(file: "ma_campus_syracuse_crouse_college", caption: "Crouse College, Syracuse University, 1904", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2016804092/")!)],
        "campus_syracuse_hall_of_languages": [Entry(file: "ma_campus_syracuse_hall_of_languages", caption: "Hall of Languages, Syracuse University, 1904", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2016804093/")!)],
        "campus_syracuse_hendricks_chapel": [Entry(file: "ma_campus_syracuse_hendricks_chapel", caption: "Hendricks Chapel, Syracuse University, postcard", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hendricks-chapel_syracuse-u.jpg")!)],
        "campus_tcd_campanile": [Entry(file: "ma_campus_tcd_campanile", caption: "The Campanile, Trinity College Dublin, 1913", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Trinity_College_Dublin_-_DPLA_-_22e3d93d9988697fc4271076aba99c4d.jpg")!)],
        "campus_tcd_old_library": [Entry(file: "ma_campus_tcd_old_library", caption: "The Old Library, Trinity College Dublin, print, 18th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:James_Malton_Trinity_College_Library_Dublin.jpg")!)],
        "campus_tcd_provosts_house": [Entry(file: "ma_campus_tcd_provosts_house", caption: "Provost's House, Trinity College Dublin, hand-coloured print, late 18th century", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2003671651/")!)],
        "campus_ttu_administration": [Entry(file: "ma_campus_ttu_administration", caption: "Administration Building, Texas Tech University, postcard, ca. 1925", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Texas_Tech_Adminstration_Building_1923.jpg")!)],
        "campus_tulane_gibson_hall": [Entry(file: "ma_campus_tulane_gibson_hall", caption: "Gibson Hall seen from Audubon Park, ca. 1900", credit: "Detroit Publishing Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Tulane_U_Gibson_Hall_from_Audubon_Park_New_Orleans_1900.jpg")!)],
        "campus_ua_maxwell_hall": [Entry(file: "ma_campus_ua_maxwell_hall", caption: "Maxwell Hall (Old Observatory), University of Alabama, 1934", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Old_University_of_Alabama_Observatory_01.jpg")!)],
        "campus_uarizona_old_main": [Entry(file: "ma_campus_uarizona_old_main", caption: "Old Main, University of Arizona, 1904", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Old_Main,_University_of_Arizona,_Tucson,_AZ,_1904.tif")!)],
        "campus_uark_old_main": [Entry(file: "ma_campus_uark_old_main", caption: "Old Main, University of Arkansas, engraving, ca. 1894", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Arkansas_Industrial_University_-_Main_Building_-_Cassier%27s_1894-03.png")!)],
        "campus_uark_peabody_hall": [Entry(file: "ma_campus_uark_peabody_hall", caption: "Peabody Hall, University of Arkansas, 1921", credit: "Frank R. Snyder, Miami University Libraries · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Peabody_Hall_1921_(3191409957).jpg")!)],
        "campus_uchicago_ida_noyes_hall": [Entry(file: "ma_campus_uchicago_ida_noyes_hall", caption: "Ida Noyes Hall, University of Chicago, 1916", credit: "Thomas Wakefield Goodspeed · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:University_of_Chicago_-_IDA_NOYES_HALL.jpg")!)],
        "campus_ucincy_van_wormer": [Entry(file: "ma_campus_ucincy_van_wormer", caption: "Van Wormer Library, University of Cincinnati, postcard, ca. 1905", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025673582/")!)],
        "campus_ucl_cruciform_building": [Entry(file: "ma_campus_ucl_cruciform_building", caption: "Cruciform Building, University College Hospital, London, lithograph, ca. 1906", credit: "Wellcome Collection · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Cruciform_Building,_University_College_Hospital,_London;_Wellcome_L0024801.jpg")!)],
        "campus_ucl_main_building": [Entry(file: "ma_campus_ucl_main_building", caption: "UCL Main Building, University College London, engraving, 1827", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_London_University_by_Thomas_Hosmer_Shepherd_1827-28.JPG")!)],
        "campus_uga_demosthenian_hall": [Entry(file: "ma_campus_uga_demosthenian_hall", caption: "Demosthenian Hall, University of Georgia, 1939", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2017886247/")!)],
        "campus_uga_lucy_cobb": [Entry(file: "ma_campus_uga_lucy_cobb", caption: "Lucy Cobb Institute, Athens, Georgia, 1939", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2017886241/")!)],
        "campus_uhouston_roy_cullen": [Entry(file: "ma_uhouston_roy_cullen_1938", caption: "Roy G. Cullen Memorial Building, preliminary drawing by Lamar Q. Cato, 1938", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Roy_G._Cullen_Memorial_building_preliminary_drawing.jpg")!)],
        "campus_uiowa_old_capitol": [Entry(file: "ma_campus_uiowa_old_capitol", caption: "Old Capitol, Iowa City, ca. 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Old_State_Capitol_at_Iowa_City_-_History_of_Iowa.jpg")!)],
        "campus_umd_rossborough_inn": [Entry(file: "ma_campus_umd_rossborough_inn-2", caption: "Rossborough Inn, Agricultural Experiment Station, ca. 1901-1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Rossborough_Inn,_Agricultural_Experiment_Station,_circa_1901-1910.jpg")!), Entry(file: "ma_campus_umd_rossborough_inn", caption: "Rossborough Inn, Maryland Agricultural College, 1913", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Rossborough_Inn,_Maryland_Agricultural_College,_1913.jpg")!)],
        "campus_umich_burton_tower": [Entry(file: "ma_umich_burton_tower_1936", caption: "Burton Memorial Tower, architect's rendering, 1936", credit: "University of Michigan · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Burton_Memorial_Tower_(Bell_Tower)_University_Of_Michigan_(1936).png")!)],
        "campus_umich_detroit_observatory": [Entry(file: "ma_campus_umich_detroit_observatory", caption: "Detroit Observatory, University of Michigan, 1906", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Detroit_Observatory_-_McCutcheon.png")!)],
        "campus_unc_old_well": [Entry(file: "ma_campus_unc_old_well", caption: "The Old Well, University of North Carolina, 1938", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2017888723/")!)],
        "campus_unisydney_great_hall": [Entry(file: "ma_campus_unisydney_great_hall", caption: "Great Hall of the University of Sydney, before 1930", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:SLNSW_8792_Sydney_University_showing_the_Great_Hall.jpg")!)],
        "campus_unl_memorial_stadium": [Entry(file: "ma_campus_unl_memorial_stadium", caption: "Memorial Stadium, University of Nebraska, postcard, ca. 1948", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:University_of_Nebraska_Memorial_Stadium_Postcard_(Curteich_8B-H1652,_c._1948).png")!)],
        "campus_uofsc_longstreet_theatre": [Entry(file: "ma_campus_uofsc_longstreet_theatre", caption: "Longstreet Theatre, University of South Carolina, postcard, ca. 1926", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Columbia_-_Gymnasium,_University_of_South_Carolina.jpg")!)],
        "campus_uoft_convocation_hall": [Entry(file: "ma_campus_uoft_convocation_hall", caption: "Convocation Hall, University of Toronto, ca. 1915", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Convocation_Hall,_University_of_Toronto_(I0016654).jpg")!)],
        "campus_uoft_hart_house": [Entry(file: "ma_campus_uoft_hart_house", caption: "Hart House, University of Toronto, ca. 1920", credit: "City of Toronto Archives · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hart_House,_University_of_Toronto_-_circa_1920.jpg")!)],
        "campus_uoft_university_college": [Entry(file: "ma_campus_uoft_university_college", caption: "University College, University of Toronto, 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:University_College_of_University_of_Toronto_in_1910.jpg")!)],
        "campus_uoregon_villard_hall": [Entry(file: "ma_campus_uoregon_villard_hall", caption: "Villard Hall, University of Oregon, postcard, 1922", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Villard_Hall_Oregon_1920.jpg")!)],
        "campus_uppsala_carolina_rediviva": [Entry(file: "ma_campus_uppsala_carolina_rediviva", caption: "Carolina Rediviva, Uppsala University, before 1915", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Carolina_Redivera_pre_1915.jpg")!)],
        "campus_uppsala_gustavianum": [Entry(file: "ma_campus_uppsala_gustavianum", caption: "The Gustavianum and Uppsala Cathedral, ca. 1900", credit: "Swedish National Heritage Board · No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Gustavianum,_Uppsala_Cathedral,_c._1900.jpg")!)],
        "campus_uppsala_linnaean_garden": [Entry(file: "ma_campus_uppsala_linnaean_garden", caption: "Linnaean Garden, Uppsala University, 1880", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:OC30_by_Upplandsmuseet.jpg")!)],
        "campus_ut_austin_battle_hall": [Entry(file: "ma_campus_ut_austin_battle_hall", caption: "Cass Gilbert's Old Library (Battle Hall), ca. 1914", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:%22Cass_Gilbert%27s_Old_Library,%22_circa_1914.png")!)],
        "campus_utokyo_akamon": [Entry(file: "ma_campus_utokyo_akamon", caption: "Akamon, Imperial University of Tokyo, ca. 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Akamon_ca._1905.jpg")!)],
        "campus_utokyo_main_gate": [Entry(file: "ma_campus_utokyo_main_gate", caption: "Main Gate, Imperial University of Tokyo, ca. 1920", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Front_gate_of_Tokyo_University_c._1920.jpg")!)],
        "campus_uva_lawn": [Entry(file: "ma_campus_uva_lawn", caption: "The Lawn, University of Virginia, 1914", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:University_of_Virginia_West_Lawn_1914.jpg")!)],
        "campus_uva_rotunda": [Entry(file: "ma_campus_uva_rotunda", caption: "The Rotunda, University of Virginia, ca. 1905", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016804724/")!)],
        "campus_uw_denny_hall": [Entry(file: "ma_campus_uw_denny_hall", caption: "Denny Hall, University of Washington, ca. 1898", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Denny_Hall,_University_of_Washington_campus,_ca_1898_(SEATTLE_2694).jpg")!)],
        "campus_vandy_kirkland_hall": [Entry(file: "ma_campus_vandy_kirkland_hall", caption: "Kirkland Hall, Vanderbilt University, postcard, ca. 1930", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kirkland_Hall,_Vanderbilt_University,_Nashville,_Tenn_(74041).jpg")!)],
        "campus_vt_lane_hall": [Entry(file: "ma_campus_vt_lane_hall", caption: "Lane Hall, Virginia Tech, ca. 1888", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Lane_Hall_c_1888-89.jpg")!)],
        "campus_washu_brookings_hall": [Entry(file: "ma_campus_washu_brookings_hall", caption: "Brookings Hall, Washington University in St. Louis, ca. 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Brookings_Hall_at_Washington_University.jpg")!)],
        "campus_washu_busch_hall": [Entry(file: "ma_campus_washu_busch_hall", caption: "Busch Hall, Washington University in St. Louis, ca. 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:PSM_V64_D362_Busch_hall_chemical_laboratory.png")!)],
        "campus_washu_francis_gymnasium": [Entry(file: "ma_campus_washu_francis_gymnasium", caption: "Francis Gymnasium, Washington University in St. Louis, ca. 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:View_of_the_Physical_Culture_Building_(later_Francis_Gymnasium,_Washington_University)_during_construction_for_the_1904_World%27s_Fair,_10_December_1903.jpg")!)],
        "campus_wayne_old_main": [Entry(file: "ma_campus_wayne_old_main", caption: "Old Main, Wayne State University, ca. 1904", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Central_High_School_historic_-_Detroit_Michigan.jpg")!)],
        "campus_wisc_science_hall": [Entry(file: "ma_campus_wisc_science_hall", caption: "Science Hall and Chemical Laboratory, University of Wisconsin, ca. 1880s-1900s", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2016797697/")!)],
        "campus_wisc_washburn_observatory": [Entry(file: "ma_campus_wisc_washburn_observatory", caption: "Washburn Observatory, University of Wisconsin–Madison, engraving, 1885", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Washburn_Observatory.jpeg")!)],
        "campus_yale_harkness_tower": [Entry(file: "ma_campus_yale_harkness_tower", caption: "Harkness Tower, November 1922", credit: "John Wallace Gillies · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Harkness_Tower_-_Nov_1922_Shadowland.jpg")!)],
        "cape-town-city-hall": [Entry(file: "ma_cape-town-city-hall", caption: "City Hall, Cape Town, painting by Robert Gwelo Goodman, 1917", credit: "Robert Gwelo Goodman · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Robert_Gwelo_Goodman_-_City_Hall,_Cape_Town_1917_-_Google_Art_Project.jpg")!), Entry(file: "ma_cape_town_city_hall_1917", caption: "City Hall, Cape Town, painting by Robert Gwelo Goodman, 1917", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Robert_Gwelo_Goodman_-_City_Hall,_Cape_Town_1917_-_Google_Art_Project.jpg")!)],
        "casa-loma": [Entry(file: "ma_casa-loma", caption: "Casa Loma, Toronto, ca. 1920s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Casa_Loma,_Toronto_-_circa_1920s.jpg")!)],
        "casablanca-old-medina": [Entry(file: "ma_casablanca-old-medina", caption: "Old Medina of Casablanca, early 20th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:%D9%85%D8%AF%D9%8A%D9%86%D8%A9_%D8%A7%D9%84%D8%AF%D8%A7%D8%B1_%D8%A7%D9%84%D8%A8%D9%8A%D8%B6%D8%A7%D8%A1_%D9%85%D8%B7%D9%84%D8%B9_%D8%A7%D9%84%D9%82%D8%B1%D9%86_%D8%A7%D9%84%D8%B9%D8%B4%D8%B1%D9%8A%D9%86.png")!)],
        "charleston_aiken_rhett_house": [Entry(file: "ma_charleston_aiken_rhett_house", caption: "Doorway of the Aiken-Rhett House, 1920s", credit: "Arnold Genthe Collection · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Doorway_of_(Aiken-Rhett_House,_48_Elizabeth_Street),_Charleston,_South_Carolina_LOC_agc.7a02977.jpg")!)],
        "charleston_circular_congregational_church": [Entry(file: "ma_charleston_circular_congregational_church", caption: "Circular Congregational Church, Charleston, 1930s", credit: "Historic American Buildings Survey · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Circular_Congregational_Church,_138-150_Meeting_Street,_Charleston,_Charleston_County,_SC_HABS_SC,10-CHAR,91-5.tif")!)],
        "charleston_city_market": [Entry(file: "ma_charleston_city_market", caption: "Charleston City Market, ca. 1910 postcard", credit: "Souvenir Post Card Co., New York City · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_Old_Market,_ca._1910_01.jpg")!)],
        "charleston_county_courthouse": [Entry(file: "ma_charleston_county_courthouse", caption: "Old County Court House, Charleston, ca. 1912 postcard", credit: "Hugh C. Leighton Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_Old_County_Court_House.jpg")!)],
        "charleston_fort_sumter": [Entry(file: "ma_charleston_fort_sumter", caption: "Fort Sumter, Charleston, 1930s-40s postcard", credit: "Published for Mason M. Rivers, Charleston by E. C. Kropp Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_Fort_Sumter.jpg")!)],
        "charleston_heyward_washington_house": [Entry(file: "ma_charleston_heyward_washington_house", caption: "Heyward-Washington House, Charleston, 1930s", credit: "Historic American Buildings Survey · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Thomas_Heyward_House,_18_Meeting_Street,_Charleston,_Charleston_County,_SC_HABS_SC,10-CHAR,1-1.tif")!)],
        "charleston_huguenot_church": [Entry(file: "ma_charleston_huguenot_church", caption: "Huguenot Church, Charleston, ca. 1910 postcard", credit: "S. H. Kress & Co. (publisher) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_Huguenot_Church.jpg")!)],
        "charleston_kahal_kadosh_beth_elohim": [Entry(file: "ma_charleston_kahal_kadosh_beth_elohim", caption: "Kahal Kadosh Beth Elohim, Charleston, postcard, ca. 1920", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kahal_Kadosh_Beth_Elohim_Synagogue-1.jpg")!)],
        "charleston_nathaniel_russell_house": [Entry(file: "ma_charleston_nathaniel_russell_house", caption: "Nathaniel Russell House, 1883", credit: "Arthur Mazyck · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Nathaniel_Russell_House_(1883).jpg")!)],
        "charleston_old_exchange_provost_dungeon": [Entry(file: "ma_charleston_old_exchange_provost_dungeon", caption: "Old Exchange and Provost Dungeon, Charleston, postcard, ca. 1906", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_The_Old_Exchange.jpg")!)],
        "charleston_st_michaels_church": [Entry(file: "ma_charleston_st_michaels_church", caption: "St. Michael's Church, Charleston, ca. 1940 postcard", credit: "Published for Martschink Sales Co. by E. C. Kropp Co., Milwa · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_St._Michael%27s_Church.jpg")!)],
        "charleston_st_philips_church": [Entry(file: "ma_charleston_st_philips_church", caption: "St. Philip's Church, Charleston, 1906 postcard", credit: "Raphael Tuck & Sons · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Charleston_-_St._Philip%27s_Church_01.jpg")!)],
        "chi-02": [Entry(file: "ma_chi-02", caption: "Tribune Tower, Chicago, ca. 1930", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/95508791/")!)],
        "chi-06": [Entry(file: "ma_chi-06", caption: "The Rookery, Chicago, 1891", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:1891_Rookery_building.jpg")!)],
        "chi-08": [Entry(file: "ma_chi-08", caption: "Carson Pirie Scott Building, Chicago, 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Carson_Pirie_Scott_building,_Chicago,_Illinois_-_Louis_Sullivan.jpg")!)],
        "chi-10": [Entry(file: "ma_chi-10", caption: "Auditorium Building and Annex, Chicago, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2008678297/")!)],
        "chi-12": [Entry(file: "ma_chi-12", caption: "Wrigley Building, Chicago, 1920s", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2007675574/")!)],
        "chi-15": [Entry(file: "ma_chi-15", caption: "Robie House, Chicago, 1955", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2020714521/")!)],
        "cle-12": [Entry(file: "ma_cle-12", caption: "Cleveland Public Library, Main Library postcard, 1928", credit: "Cleveland Public Library · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cleveland_Public_Library_Postcards_Main_Library-_Exterior_-_DPLA_-_0490aa4bbe5cb596addf515c97d22a83_(page_1).jpg")!)],
        "cn_giant_wild_goose_pagoda": [Entry(file: "ma_cn_giant_wild_goose_pagoda", caption: "Giant Wild Goose Pagoda, Xi'an, 1911", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:%E8%A5%BF%E5%AE%89%E5%BA%9C%E5%A4%A7%E9%9B%81%E5%A1%94.jpg")!)],
        "cn_xian_city_wall": [Entry(file: "ma_cn_xian_city_wall", caption: "Xi'an City Wall, ca. 1906", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:%E8%A5%BF%E5%AE%89%E5%BA%9C%E5%AE%89%E8%BF%9C%E9%97%A8.jpg")!)],
        "co_cartagena_cathedral": [Entry(file: "ma_co_cartagena_cathedral", caption: "Cartagena Cathedral, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Catedral_de_Cartagena_de_Indias-Antigua.jpg")!)],
        "co_murallas_cartagena": [Entry(file: "ma_co_murallas_cartagena", caption: "Las Murallas de Cartagena, postcard, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Postal_Las_Murallas-_Cartagena_de_Indias.jpg")!)],
        "co_palacio_inquisicion": [Entry(file: "ma_co_palacio_inquisicion", caption: "Palacio de la Inquisición, Cartagena, 1893", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cartagena,_La_Inquisicion.jpg")!)],
        "columbus_in_first_christian_church": [Entry(file: "ma_columbus_in_first_christian_church", caption: "First Christian Church (Tabernacle Church of Christ), Columbus, Indiana, 1940s", credit: "Boston Public Library, Tichnor Brothers · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Tabernacle_Church_of_Christ,_Columbus,_Indiana_(73833).jpg")!)],
        "convent-of-san-francisco": [Entry(file: "ma_convent-of-san-francisco", caption: "Lima and the Convent of San Francisco, 1868", credit: "Prints and Photographs Division · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Lima._The_Convent_of_San_Francisco_LCCN2006679728.jpg")!)],
        "cph_amalienborg": [Entry(file: "ma_cph_amalienborg", caption: "Amalienborg Palace, Copenhagen, ca. 1910 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025703900/")!)],
        "cph_grundtvig": [Entry(file: "ma_cph_grundtvig", caption: "Grundtvig's Church under construction, Copenhagen, 1926", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Grundtvig%27s_Church_under_construction,_1926.png")!)],
        "dal_adolphus_hotel": [Entry(file: "ma_dal_adolphus_hotel", caption: "Adolphus Hotel, Dallas, postcard, ca. 1920", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2018645165/")!)],
        "dal_old_red": [Entry(file: "ma_dal_old_red", caption: "Dallas County Courthouse (Old Red), postcard, 1909", credit: "Raphael Tuck & Sons · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Dallas_County_Courthouse_(1909).jpg")!)],
        "dc-01": [Entry(file: "ma_dc-01", caption: "The United States Capitol, Washington D.C., ca. 1860", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Capitol_of_the_United_States,_Washington,_D.C_-_NARA_-_525116.jpg")!)],
        "dc-03": [Entry(file: "ma_dc-03", caption: "Library of Congress Jefferson Building, Washington, ca. 1902", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Library_of_Congress,_Washington,_D.C._-_c._1902.jpg")!)],
        "dc-08": [Entry(file: "ma_dc-08", caption: "Union Station, Washington, D.C., 1908", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:D.C._Washington._Union_Station._1908._Exterior_LCCN2005693079.jpg")!)],
        "den-09": [Entry(file: "ma_den-09", caption: "Brown Palace Hotel, Denver, ca. 1906", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2025663140/")!)],
        "den-13": [Entry(file: "ma_den-13", caption: "Daniels & Fisher Tower, Denver, 1911", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/98511141/")!)],
        "dublin-castle": [Entry(file: "ma_dublin-castle", caption: "Dublin Castle and Chapel, ca. 1903", credit: "Detroit Publishing Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Dublin_Castle_and_Chapel_(NBY_443262).jpg")!)],
        "dublin-trinity-college": [Entry(file: "ma_dublin-trinity-college", caption: "Trinity College Dublin front on College Green, photochrom, ca. 1890-1900", credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002717401/")!)],
        "edinburgh-royal-mile": [Entry(file: "ma_edinburgh-royal-mile", caption: "Royal Mile, Edinburgh, 1850", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Thomas_Keith15.jpg")!)],
        "edinburgh-scott-monument": [Entry(file: "ma_edinburgh-scott-monument", caption: "Scott Monument, Edinburgh, ca. 1903", credit: "Detroit Publishing Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Scott%27s_Monument,_Edinburgh_(NBY_438399).jpg")!)],
        "flinders-street-station": [Entry(file: "ma_flinders-street-station", caption: "Flinders Street Station, Melbourne, 1927", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Swanston_and_Flinders_St_intersection_1927.jpg")!)],
        "florence-santa-croce": [Entry(file: "ma_florence-santa-croce", caption: "Basilica of Santa Croce, Florence, 1913", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Basilica_di_Santa_Croce_-_DPLA_-_51597ecaa395acbcd1cfeab91840fd48.jpg")!)],
        "fort_worth_flatiron_building": [Entry(file: "ma_fort_worth_flatiron_building", caption: "Flatiron Building, Fort Worth, 1914", credit: "Frey Wholesale Postcard Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Flat_Iron_Building_(20088486).jpg")!)],
        "fort_worth_sinclair_building": [Entry(file: "ma_fort_worth_sinclair_building", caption: "Sinclair Building, Fort Worth, 1930s postcard", credit: "E. C. Kropp Co. (Milwaukee) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Sinclair_Building_(20107676).jpg")!)],
        "fort_worth_st_patrick_cathedral": [Entry(file: "ma_fort_worth_st_patrick_cathedral", caption: "St. Patrick Cathedral, Fort Worth, postcard, 1912", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:St._Patrick%27s_Church_(20088520).jpg")!)],
        "fort_worth_tarrant_county_courthouse": [Entry(file: "ma_fort_worth_tarrant_county_courthouse", caption: "Tarrant County Courthouse, Fort Worth, ca. 1908", credit: "Frey Post Card & News Co. (Fort Worth) · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Tarrant_County_Court_House_(20088586).jpg")!)],
        "fr_promenade_des_anglais": [Entry(file: "ma_fr_promenade_des_anglais", caption: "Promenade des Anglais, Nice, 1930s postcard", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Nice-Promenade_des_Anglais-Gilleta_177.jpg")!)],
        "ge_metekhi_church": [Entry(file: "ma_ge_metekhi_church", caption: "Metekhi Church, Tbilisi, engraving, 1884", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Metekhi_church_in_Tbilisi.JPG")!)],
        "ge_narikala_fortress": [Entry(file: "ma_ge_narikala_fortress", caption: "Narikala Fortress, Tbilisi, 1911", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Narikala_1911.jpg")!)],
        "ge_tbilisi_botanical_garden": [Entry(file: "ma_ge_tbilisi_botanical_garden", caption: "Botanical Garden below Narikala, Tiflis (Tbilisi), photochrom, ca. 1890-1900", credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2001697510/")!)],
        "glasgow_city_chambers": [Entry(file: "ma_glasgow_city_chambers", caption: "George Square and Municipal Buildings, Glasgow, ca. 1905", credit: "Frederick Hartmann · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Glasgow._George_Square_and_Municipal_Buildings.jpg")!)],
        "glasgow_kelvingrove": [Entry(file: "ma_glasgow_kelvingrove", caption: "Kelvingrove Art Gallery, Glasgow, ca. 1903", credit: "Raphael Tuck & Sons · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Fine_Art_Galleries_Glasgow_(NBY_442326).jpg")!)],
        "glasgow_school_of_art": [Entry(file: "ma_glasgow_school_of_art", caption: "Glasgow School of Art, postcard, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Glasgow_School_of_Art_original_postcard_c.1910._3.jpg")!)],
        "glbl_apple_carnegie_library": [Entry(file: "ma_glbl_apple_carnegie_library", caption: "Carnegie Library, Mount Vernon Square, Washington, D.C., ca. 1910", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/90712652/")!)],
        "granada_corral_del_carbon": [Entry(file: "ma_granada_corral_del_carbon", caption: "Corral del Carbón, Granada, 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Carbon-antiguo2.jpg")!)],
        "granada_granada_cathedral": [Entry(file: "ma_granada_granada_cathedral", caption: "Granada Cathedral, 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Katedralen_i_Granada_-_TEK_-_TEKA0117022.tif")!)],
        "granada_granada_charterhouse": [Entry(file: "ma_granada_granada_charterhouse", caption: "Granada Charterhouse, 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Klostret_la_Cartuja,_Granada_-_TEK_-_TEKA0117459.tif")!)],
        "granada_san_juan_de_dios_hospital": [Entry(file: "ma_granada_san_juan_de_dios_hospital", caption: "San Juan de Dios Hospital, Granada, magazine illustration, 1897", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:1897-10-02,_Blanco_y_Negro,_El_nuevo_hospital_de_San_Juan_de_Dios,_Irigoyen_(cropped)_Fachada_del_antiguo_hospital.jpg")!)],
        "gyeongbokgung-palace": [Entry(file: "ma_gyeongbokgung-palace", caption: "Gwanghwamun Gate of Gyeongbokgung Palace, ca. 1904", credit: "Angus Hamilton, En Corée · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hamilton_-_En_Cor%C3%A9e_-_p165.png")!)],
        "hamburg_dammtor_station": [Entry(file: "ma_hamburg_dammtor_station", caption: "Dammtor station, Hamburg, postcard, 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Bf_Dammtor_1903.jpg")!), Entry(file: "ma_hamburg_dammtor_station-2", caption: "New Dammtor station, Hamburg, ca. 1900", credit: "Knackstedt & Näther · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hamburg,_Hamburg_-_Neuer_Dammtorbahnhof_(Zeno_Ansichtskarten).jpg")!)],
        "hamburg_laeiszhalle": [Entry(file: "ma_hamburg_laeiszhalle", caption: "Laeiszhalle, Hamburg, 1908", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Pincerno_Musikhalle_1908_I.jpg")!)],
        "hamburg_st_catherines_church": [Entry(file: "ma_hamburg_st_catherines_church", caption: "St. Catherine's Church, Hamburg, ca. 1910", credit: "Library of Congress, Bain News Service", link: URL(string: "https://www.loc.gov/item/2014697155/")!)],
        "hanoi_presidential_palace": [Entry(file: "ma_hanoi_presidential_palace", caption: "Presidential Palace, Hanoi, postcard, early 20th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hano%C3%AF_-_Palais_du_Gouverneur_G%C3%A9n%C3%A9ral.jpg")!)],
        "hcmc-notre-dame": [Entry(file: "ma_hcmc-notre-dame", caption: "Notre-Dame Cathedral Basilica of Saigon, Ho Chi Minh City, 1895", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Fl_ches_de_la_Cath_drale_de_Sa_gon.jpg")!)],
        "hnl-01": [Entry(file: "ma_hnl-01", caption: "Iolani Palace, Honolulu, HABS photograph", credit: "Library of Congress, Historic American Buildings Survey", link: URL(string: "https://www.loc.gov/item/hi0047/")!)],
        "hnl-02": [Entry(file: "ma_hnl-02", caption: "Aliʻiōlani Hale, Honolulu, ca. 1883", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Government_Building_(2),_photograph_by_Brother_Bertram.jpg")!)],
        "hnl-10": [Entry(file: "ma_hnl-10", caption: "Kawaiahaʻo Church, Honolulu, ca. 1857", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kawaiahao_Church,_Honolulu,_in_1857.jpg")!)],
        "hou-10": [Entry(file: "ma_hou-10", caption: "Niels Esperson Building, Houston, night view, 1927", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2023638966/")!)],
        "house-of-the-black-madonna": [Entry(file: "ma_house-of-the-black-madonna", caption: "House of the Black Madonna, Celetná Street, ca. 1910", credit: "Jos. Kubelík, Světozor · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:House_of_the_Black_Madonna.jpg")!)],
        "in_amber_fort": [Entry(file: "ma_in_amber_fort", caption: "Amber Fort, Jaipur, engraving, 1858", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Amber_Fort,_Jaipur,_c1858.jpg")!)],
        "in_city_palace_jaipur": [Entry(file: "ma_in_city_palace_jaipur", caption: "City Palace, Jaipur, 1895", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Palace,_Jeypur.jpg")!)],
        "in_hawa_mahal": [Entry(file: "ma_in_hawa_mahal", caption: "Hawa Mahal, Jaipur, 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hawa_Mahal_in_the_1900s.jpg")!)],
        "in_jantar_mantar_jaipur": [Entry(file: "ma_in_jantar_mantar_jaipur", caption: "Jantar Mantar, Jaipur, 1928", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Jantar_Mantar_at_Jaipur_-_1928.JPG")!)],
        "ist_dolmabahce_palace": [Entry(file: "ma_ist_dolmabahce_palace", caption: "Dolmabahce Palace from the Bosphorus, ca. 1890", credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2003653121/")!)],
        "ist_maidens_tower": [Entry(file: "ma_ist_maidens_tower", caption: "Maiden's Tower, Istanbul, ca. 1880", credit: "Library of Congress, Abdullah Freres", link: URL(string: "https://www.loc.gov/item/2003671218/")!)],
        "kansas_city_union_station": [Entry(file: "ma_kansas_city_union_station", caption: "Kansas City Union Station, ca. 1914", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016818238/")!)],
        "kl-batu-caves": [Entry(file: "ma_kl-batu-caves", caption: "Batu Caves, Kuala Lumpur, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:KITLV_-_79953_-_Kleingrothe,_C.J._-_Medan_-_Batu_Caves_near_Kuala_Lumpur_-_circa_1910.tif")!)],
        "krakow_barbican": [Entry(file: "ma_krakow_barbican", caption: "Barbican, Kraków, painting, 1799", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Krakow_Barbakan_Zygmunt_Vogel.jpg")!)],
        "krakow_cloth_hall": [Entry(file: "ma_krakow_cloth_hall", caption: "Cloth Hall, Kraków, 1873", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Sukiennice_z_syndykowka_i_kramami.jpg")!)],
        "krakow_collegium_maius": [Entry(file: "ma_krakow_collegium_maius", caption: "Collegium Maius, Kraków, 1864", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Walery_Rzewuski,_Collegium_Maius_w_Krakowie,_MHF_20094_II_(MuFo).jpg")!)],
        "krakow_st_florians_gate": [Entry(file: "ma_krakow_st_florians_gate", caption: "St. Florian's Gate, Kraków, engraving, before 1836", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:La_Porte_de_St_Florian_a_Krakovie_nie_po_1836_(78812764).jpg")!)],
        "krakow_st_marys_basilica": [Entry(file: "ma_krakow_st_marys_basilica", caption: "St. Mary's Basilica, Kraków, ca. 1894", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Wilhelm_Kleinberg,_Krak%C3%B3w,_Ko%C5%9Bci%C3%B3%C5%82_Mariacki,_MHF_104_II_8_(MuFo).jpg")!)],
        "krakow_town_hall_tower": [Entry(file: "ma_krakow_town_hall_tower", caption: "Town Hall Tower, Kraków, ca. 1870", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Ratusz_1870Krieger.jpg")!)],
        "la_bradbury_building": [Entry(file: "ma_la_bradbury_building", caption: "Bradbury Building, Broadway and Third Street, Los Angeles, 1894", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Bradbury_Building_1894.jpg")!)],
        "lk_galle_face_green": [Entry(file: "ma_lk_galle_face_green", caption: "Galle Face, Colombo, 1901", credit: "New York Public Library · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Galle_Face,_Colombo_(Ceylon)_(NYPL_Hades-2359783-4044548).jpg")!)],
        "lk_national_museum_colombo": [Entry(file: "ma_lk_national_museum_colombo", caption: "National Museum of Colombo, illustration, 1896", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:PSM_V71_D493_Colombo_city_museum_1896.jpg")!)],
        "madrid-retiro-park": [Entry(file: "ma_madrid-retiro-park", caption: "Retiro Park, Puerta de Alfonso XII, Madrid, postcard, 1930s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Madrid,_postales_138.jpg")!)],
        "manila-san-agustin-church": [Entry(file: "ma_manila-san-agustin-church", caption: "San Agustín Church (Manila), 1880", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:San_Agustin_Church,_Manila_after_the_1880_earthquake.jpg")!)],
        "mao-palacete-provincial": [Entry(file: "ma_mao-palacete-provincial", caption: "Palacete Provincial, Manaus, early 20th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Pal%C3%A1cio_Provincial_Manaus_1.jpg")!)],
        "marseille_abbey_of_saint_victor": [Entry(file: "ma_marseille_abbey_of_saint_victor", caption: "Abbey of Saint-Victor, Marseille, 1937", credit: "Swedish National Heritage Board · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Abbey_of_St._Victor,_Marseille,_France_(8134272650).jpg")!)],
        "meiji-jingu": [Entry(file: "ma_meiji-jingu", caption: "Meiji Jingu, postcard print, ca. 1926", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Emperor-Meiji-Empress-Shoken-Meiji-Shrine-c1926.png")!)],
        "mex_postal_palace": [Entry(file: "ma_mex_postal_palace", caption: "Palacio de Correos de México, Mexico City, 1908", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Palau_de_Correus_-_M%C3%A8xic_2.jpg")!)],
        "mia-01": [Entry(file: "ma_mia-01", caption: "News Building (Freedom Tower), Miami, 1925 postcard", credit: "Curt Teich & Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Miami_-_News_Building.jpg")!)],
        "mia-03": [Entry(file: "ma_mia-03", caption: "The Carlyle, Miami Beach, postcard ca. 1945", credit: "Curt Teich & Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Miami_Beach_-_The_Carlyle_Hotel.jpg")!)],
        "mia-08": [Entry(file: "ma_mia-08", caption: "Miami Biltmore Hotel, Coral Gables, ca. 1935 postcard", credit: "Curt Teich & Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Coral_Gables_-_Miami_Biltmore.jpg")!)],
        "mil_castello": [Entry(file: "ma_mil_castello", caption: "Castello Sforzesco, Rocchetta courtyard, Milan, ca. 1910 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025711759/")!)],
        "milwaukee_basilica_of_st_josaphat": [Entry(file: "ma_milwaukee_basilica_of_st_josaphat", caption: "Basilica of St. Josaphat, Milwaukee, 1930s", credit: "Historic American Buildings Survey · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Basilica_of_St._Josaphat,_601_West_Lincoln_Avenue,_Milwaukee,_Milwaukee_County,_WI_HABS_WIS,40-MILWA,28-1.tif")!)],
        "milwaukee_city_hall": [Entry(file: "ma_milwaukee_city_hall", caption: "Milwaukee City Hall, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016808468/")!)],
        "milwaukee_pfister_hotel": [Entry(file: "ma_milwaukee_pfister_hotel", caption: "Hotel Pfister, Milwaukee, ca. 1905", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016801932/")!)],
        "montreal-city-hall": [Entry(file: "ma_montreal-city-hall", caption: "City Hall, Montreal, 1890", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016801882/")!)],
        "montreal_mont_royal": [Entry(file: "ma_montreal_mont_royal", caption: "Mount Royal Park, Montreal, ca. 1880–1887", credit: "Rijksmuseum · CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Mount_Royal_Park_in_Montr%C3%A9al_(Canada)_Mount_Royal_Park,_Montreal_(titel_op_object),_RP-F-F01048-I.jpg")!)],
        "msp-06": [Entry(file: "ma_msp-06", caption: "Minnesota State Capitol, St. Paul, 1908", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016814524/")!)],
        "msp-10": [Entry(file: "ma_msp-10", caption: "James J. Hill House, St. Paul, HABS photograph", credit: "Library of Congress, Historic American Buildings Survey", link: URL(string: "https://www.loc.gov/item/mn0013/")!)],
        "munich_asam_church": [Entry(file: "ma_munich_asam_church", caption: "Asam Church, Munich, postcard, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:M%C3%BCnchen,_Bayern_-_St._Johann-Nepomuk-Kirche_(Zeno_Ansichtskarten).jpg")!)],
        "munich_theatine_church": [Entry(file: "ma_munich_theatine_church", caption: "Theatine Church, Munich, ca. 1865", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Photo_-_M%C3%BCnchen_-_Theatinerkirche_-_G_B%C3%B6ttger_-_um_1865.jpg")!)],
        "muscat-al-jalali-fort": [Entry(file: "ma_muscat-al-jalali-fort", caption: "Fort Al Jalali, Muscat, 1903", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Muscat_harbor.jpg")!)],
        "mx_hospicio_cabanas": [Entry(file: "ma_mx_hospicio_cabanas", caption: "Hospicio Cabañas, Guadalajara, 1860", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Hospicio_Caba%C3%B1as,_Guadalajara_(ca._1860).jpg")!)],
        "mx_teatro_degollado": [Entry(file: "ma_mx_teatro_degollado", caption: "Teatro Degollado, Guadalajara, 1885", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Teatro_Degollado_de_Guadalajara_c.1885-1890.jpg")!)],
        "nap-02": [Entry(file: "ma_nap-02", caption: "Galleria Umberto I, Naples, postcard, ca. 1890", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025711873/")!)],
        "nap-10": [Entry(file: "ma_nap-10", caption: "Tomb of Mary of Valois in Santa Chiara, before the 1943 bombing", credit: "CC0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Napoli,_basilica_di_Santa_Chiara,_sepolcro_di_Maria_di_Valois,_prima_del_bombardamento_dell%27_agosto_1943.jpg")!)],
        "nap-11": [Entry(file: "ma_nap-11", caption: "Cappella Sansevero, interior, 19th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Napoli,_Cappella_Sansevero,_interno.jpg")!)],
        "nc_biltmore_estate": [Entry(file: "ma_nc_biltmore_estate", caption: "Biltmore House, Asheville, ca. 1902", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Biltmore_Estate_Asheville_North_Carolina.jpg")!), Entry(file: "ma_nc_biltmore_estate-2", caption: "Biltmore House, Asheville, postcard, ca. 1902", credit: "Detroit Photographic Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Biltmore_House,_Asheville,_NC_(NBY_429437).jpg")!)],
        "nc_omni_grove_park_inn": [Entry(file: "ma_nc_omni_grove_park_inn", caption: "Grove Park Inn, Asheville, ca. 1913", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2003663489/")!)],
        "nola_custom_house": [Entry(file: "ma_nola_custom_house", caption: "U.S. Custom House, New Orleans, ca. 1890", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016797867/")!)],
        "nola_gallier_hall": [Entry(file: "ma_nola_gallier_hall", caption: "City Hall (Gallier Hall), New Orleans, 1937", credit: "Library of Congress, Historic American Buildings Survey", link: URL(string: "https://www.loc.gov/item/2017887062/")!)],
        "nola_hotel_monteleone": [Entry(file: "ma_nola_hotel_monteleone", caption: "Hotel Monteleone, New Orleans, postcard, early 20th century", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:New_Orleans_LA_-_New_Hotel_Monteleone_(NBY_432204).jpg")!)],
        "nola_old_ursuline_convent": [Entry(file: "ma_nola_old_ursuline_convent", caption: "Old Ursuline Convent, New Orleans, ca. 1920", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2018705693/")!)],
        "nola_st_louis_cathedral": [Entry(file: "ma_nola_st_louis_cathedral", caption: "Jackson Square and St. Louis Cathedral, New Orleans, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2017658694/")!)],
        "np_pashupatinath_temple": [Entry(file: "ma_np_pashupatinath_temple", caption: "Pashupatinath Temple, Kathmandu, ca. 1927", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Pashupati1927.jpg")!)],
        "np_swayambhunath": [Entry(file: "ma_np_swayambhunath", caption: "Swayambhunath, Kathmandu, engraving, 1877", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_famous_Swayambhunath_Temple_in_Kathmandu,_an_engraving_from_1877.jpg")!)],
        "nsh_customs_house": [Entry(file: "ma_nsh_customs_house", caption: "U.S. Custom House, Nashville, engraving, 1875", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2005693132/")!)],
        "nsh_john_seigenthaler_bridge": [Entry(file: "ma_nsh_john_seigenthaler_bridge", caption: "Shelby Street Bridge under construction, ca. 1908", credit: "Metro Nashville Archives · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Shelby_Street_Bridge.jpg")!)],
        "nsh_state_capitol": [Entry(file: "ma_nsh_state_capitol", caption: "Tennessee State Capitol, Nashville, 1901", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016808691/")!)],
        "nsh_the_parthenon": [Entry(file: "ma_nsh_the_parthenon", caption: "The Parthenon, Nashville, panorama, 1909", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2007662806/")!)],
        "nyc-01": [Entry(file: "ma_nyc-01", caption: "Empire State Building, New York, postcard, 1931", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025672526/")!)],
        "nyc-10": [Entry(file: "ma_nyc-10", caption: "Grand Central Terminal, New York, 1927", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2003677155/")!)],
        "oak_park_laura_gale_house": [Entry(file: "ma_oak_park_gale_house_1910", caption: "Laura Gale House, perspective and plan from the Wasmuth portfolio, 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Print,_Perspective_and_Plan_for_Gale_House,_Oak_Park,_IL,_1910_(CH_18635901).jpg")!)],
        "oak_park_pleasant_home": [Entry(file: "ma_oak_park_pleasant_home", caption: "Pleasant Home, Oak Park, 1899", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Farson_Pleasant_Home.jpg")!)],
        "osaka-sumiyoshi-taisha": [Entry(file: "ma_osaka-sumiyoshi-taisha", caption: "Sumiyoshi Shrine, Osaka, 1907", credit: "New York Public Library · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Sumiyoshi_Shrine,_Osaka_(NYPL_Hades-2360384-4044183).jpg")!)],
        "oslo-akershus-fortress": [Entry(file: "ma_oslo-akershus-fortress", caption: "Akershus Fortress, Oslo, early 20th century", credit: "National Library of Norway · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:139_Oslo._Akershus_-_no-nb_digifoto_20151210_00058_bldsa_PK08976.jpg")!)],
        "oslo-royal-palace": [Entry(file: "ma_oslo-royal-palace", caption: "Royal Palace, Oslo, early 20th century", credit: "National Library of Norway · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:128_Oslo._Slottet_-_no-nb_digifoto_20151029_00017_bldsa_PK10644.jpg")!)],
        "pdx_custom_house": [Entry(file: "ma_pdx_custom_house", caption: "U.S. Custom House, Portland, Oregon, ca. 1908 postcard", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:US_Custom_House,_Portland,_Oregon.jpg")!)],
        "pdx_pioneer_courthouse": [Entry(file: "ma_pdx_pioneer_courthouse", caption: "Pioneer Courthouse, Portland, 1875", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Pioneer_Courthouse_1875.jpg")!)],
        "pdx_union_station": [Entry(file: "ma_pdx_union_station", caption: "Union Station, Portland, Oregon, postcard", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Union_Station,_Portland,_Oregon_(74160).jpg")!)],
        "pek_forbidden_city": [Entry(file: "ma_pek_forbidden_city", caption: "Hall of Supreme Harmony, Forbidden City, Beijing, graphite drawing, ca. 1860", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2004673469/")!)],
        "phi-01": [Entry(file: "ma_phi-01", caption: "City Hall, Philadelphia, ca. 1905", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016804659/")!)],
        "phi-02": [Entry(file: "ma_phi-02", caption: "Independence Hall, Philadelphia, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2008679522/")!)],
        "phi-06": [Entry(file: "ma_phi-06", caption: "Pennsylvania Academy of the Fine Arts (PAFA), Philadelphia, 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:PAFA_1900_from_Library_of_Congress_(cropped).jpg")!)],
        "phi-08": [Entry(file: "ma_phi-08", caption: "Reading room of the University of Pennsylvania Library (now Fisher Fine Arts Library), ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Fisher_Fine_Arts_Library_Reading_Room_1900.png")!)],
        "phi-13": [Entry(file: "ma_phi-13", caption: "Masonic Temple, Philadelphia, ca. 1905", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016805333/")!)],
        "pit-09": [Entry(file: "ma_pit-09-b", caption: "Allegheny County Courthouse and Jail, print from H. H. Richardson and His Works, 1888", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Allegheny_County_Buildings,_Pittsburgh_(from_Henry_Hobson_Richardson_and_His_Works.jpg")!), Entry(file: "ma_pit_allegheny_courthouse_1888", caption: "Allegheny County Courthouse and Jail, Pittsburgh, engraving, 1888", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Allegheny_County_Buildings,_Pittsburgh_(from_Henry_Hobson_Richardson_and_His_Works.jpg")!)],
        "poa-theatro-sao-pedro": [Entry(file: "ma_poa-theatro-sao-pedro", caption: "Theatro São Pedro, Porto Alegre, 1860", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Theatro_s%C3%A3o_pedro_1860.jpg")!)],
        "porto_church_of_sao_francisco": [Entry(file: "ma_porto_church_of_sao_francisco", caption: "Church of São Francisco, Porto, engraving, 1839", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Church_of_St_Francisco,_Oporto.jpg")!)],
        "porto_maria_pia_bridge": [Entry(file: "ma_porto_maria_pia_bridge", caption: "Maria Pia Bridge, Porto, engraving, 1877", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Ponte_d_maria_pia.jpg")!)],
        "porto_palacio_da_bolsa": [Entry(file: "ma_porto_palacio_da_bolsa", caption: "Palácio da Bolsa, Porto, 1897", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Palacio_da_Bolsa.jpg")!)],
        "riga_albert_street": [Entry(file: "ma_riga_albert_street", caption: "Albert Street, Riga, postcard, ca. 1913", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Alberta_iela_pirms_1914.jpg")!)],
        "riga_castle": [Entry(file: "ma_riga_castle", caption: "Riga Castle, drawing, 1760s", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Riga_castle_from_Daugava_in_1760s_by_Brotze.jpg")!)],
        "riga_house_of_the_blackheads": [Entry(file: "ma_riga_house_of_the_blackheads", caption: "House of the Blackheads, Riga, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Riga_house_of_the_blackheads.jpg")!)],
        "riga_latvian_national_museum_of_art": [Entry(file: "ma_riga_latvian_national_museum_of_art", caption: "Latvian National Museum of Art, Riga, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Latvian_National_Museum_of_Art.jpg")!)],
        "riga_latvian_national_opera": [Entry(file: "ma_riga_latvian_national_opera", caption: "Latvian National Opera, Riga, postcard, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:National_Opera_House_Riga.jpg")!)],
        "riga_nativity_cathedral": [Entry(file: "ma_riga_nativity_cathedral", caption: "Nativity of Christ Cathedral, Riga, photochrom, ca. 1890-1900", credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002718786/")!)],
        "riga_st_peters_church": [Entry(file: "ma_riga_st_peters_church", caption: "St. Peter's Church behind war-damaged Old Town buildings, 1941", credit: "Carl Kadelke, National Library of Latvia · CC BY 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Damaged_buildings_of_the_Riga_Old_Town_and_St._Peter%27s_Church_during_the_World_War_II,_1939-1945.jpg")!)],
        "rom_doria_pamphilj": [Entry(file: "ma_rom_doria_pamphilj", caption: "Palazzo Doria Pamphilj, Rome, 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Gardens_of_Italy_Palazzo_Doria_Courtyard_0115.jpg")!)],
        "rom_villa_medici": [Entry(file: "ma_rom_villa_medici", caption: "Villa Medici, Rome, ca. 1900 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025712398/")!)],
        "rotterdam_city_hall": [Entry(file: "ma_rotterdam_city_hall", caption: "Coolsingel with Rotterdam City Hall, 1926", credit: "Rijksdienst voor het Cultureel Erfgoed · CC BY-SA 4.0 · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Straatbeeld_van_de_Coolsingel_-_Rotterdam_-_20191960_-_RCE.jpg")!)],
        "rotterdam_witte_huis": [Entry(file: "ma_rotterdam_witte_huis", caption: "Witte Huis, Rotterdam, ca. 1890", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Rotterdam_Het_Witte_Huis_1900.jpg")!)],
        "royal-exhibition-building": [Entry(file: "ma_royal-exhibition-building", caption: "Royal Exhibition Building, Melbourne, souvenir postcard, 1907", credit: "State Library Victoria · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Royal_Exhibition_Building_postcard_souvenir.jpg")!)],
        "ru_church_savior_on_blood": [Entry(file: "ma_ru_church_savior_on_blood", caption: "Church of the Savior on Blood, St. Petersburg, ca. 1905", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:SPB_Saviour_on_the_Blood_1905-1915.jpg")!)],
        "ru_winter_palace": [Entry(file: "ma_ru_winter_palace", caption: "Winter Palace from the Neva, St. Petersburg, ca. 1890", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2014646334/")!)],
        "san_diego_cabrillo_bridge": [Entry(file: "ma_san_diego_cabrillo_bridge", caption: "Cabrillo Bridge, San Diego, 1915 postcard", credit: "Panama-California Exposition · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cabrillo_Bridge,_Panama-California_Exposition,_Balboa_Park.jpg")!)],
        "san_diego_old_point_loma_lighthouse": [Entry(file: "ma_san_diego_old_point_loma_lighthouse", caption: "Old Point Loma Lighthouse, San Diego, ca. 1908 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025662529/")!)],
        "san_diego_santa_fe_depot": [Entry(file: "ma_san_diego_santa_fe_depot", caption: "Santa Fe Depot, San Diego, ca. 1923", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025662580/")!)],
        "san_diego_spreckels_organ_pavilion": [Entry(file: "ma_san_diego_spreckels_organ_pavilion", caption: "Outdoor organ concert at the Spreckels Organ Pavilion, 1915", credit: "Panama-California Exposition guide · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:SpreckelsOrganPavilionConcertPanamaCaliforniaExpoFeb1915.jpg")!)],
        "san_diego_us_grant_hotel": [Entry(file: "ma_san_diego_us_grant_hotel", caption: "U.S. Grant Hotel, San Diego, 1913 postcard", credit: "Detroit Publishing Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:U.S._Grant_Hotel,_San_Diego,_Calif.jpg")!)],
        "sanaa-old-city": [Entry(file: "ma_sanaa-old-city", caption: "Old Sana'a, 1907", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Sanaa-1907-26.jpg")!)],
        "savannah_andrew_low_house": [Entry(file: "ma_savannah_andrew_low_house", caption: "Andrew Low House, Savannah, 1939", credit: "Frances Benjamin Johnston · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Andrew_Low_House_01.jpg")!)],
        "savannah_cathedral_st_john_the_baptist": [Entry(file: "ma_savannah_cathedral_st_john_the_baptist", caption: "Cathedral Basilica of St. John the Baptist, Savannah, before 1914", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Cathedral_of_St._John_the_Baptist,_Savannah,_Georgia.jpg")!)],
        "savannah_christ_church": [Entry(file: "ma_savannah_christ_church", caption: "Christ Church, Savannah, 1930s-40s postcard", credit: "Boston Public Library · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Old_Christ_Church,_founded_1733,_Savannah,_Ga._(8367065477).jpg")!)],
        "savannah_city_hall": [Entry(file: "ma_savannah_city_hall", caption: "Savannah City Hall, ca. 1907", credit: "Scan by NYPL · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:City_Hall,_Savannah,_Ga_(NYPL_b12647398-68633).tiff")!)],
        "savannah_cotton_exchange": [Entry(file: "ma_savannah_cotton_exchange", caption: "Savannah Cotton Exchange, ca. 1904", credit: "Detroit Publishing Co. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Savannah_Cotton_Exchange.png")!)],
        "savannah_green_meldrim_house": [Entry(file: "ma_savannah_green_meldrim_house", caption: "Green-Meldrim House, Savannah, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016818109/")!)],
        "savannah_independent_presbyterian_church": [Entry(file: "ma_savannah_independent_presbyterian_church", caption: "Independent Presbyterian Church, Savannah, before 1923", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Savannah_GA_Independent_Presby_PHS935.jpg")!)],
        "savannah_isaiah_davenport_house": [Entry(file: "ma_savannah_isaiah_davenport_house", caption: "Isaiah Davenport House, Savannah, 1939", credit: "Library of Congress, Historic American Buildings Survey", link: URL(string: "https://www.loc.gov/item/2017886419/")!)],
        "savannah_juliette_gordon_low_birthplace": [Entry(file: "ma_savannah_juliette_gordon_low_birthplace", caption: "Wayne-Gordon House (Juliette Gordon Low Birthplace), Savannah, 1936", credit: "Historic American Buildings Survey · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Wayne-Gordon_House_(Savannah,_Georgia).jpg")!)],
        "savannah_owens_thomas_house": [Entry(file: "ma_savannah_owens_thomas_house", caption: "Owens–Thomas House, Savannah, 1936", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Richardson-Maxwell-Owen-Thomas_House,_124_Abercorn_Street_(Savannah,_Georgia).jpg")!)],
        "savannah_telfair_academy": [Entry(file: "ma_savannah_telfair_academy", caption: "Telfair Academy, Savannah, ca. 1900", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2016796087/")!)],
        "sea_pike_place": [Entry(file: "ma_sea_pike_place", caption: "Pike Place Market, Seattle, ca. 1910", credit: "No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Pike_Place_Market,_Seattle,_Washington_(4861196306).jpg")!)],
        "sea_smith_tower": [Entry(file: "ma_sea_smith_tower", caption: "Smith Tower, Seattle, 1914", credit: "Asahel Curtis · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Seattle_-_Smith_Tower_1914.jpg")!)],
        "sf-03": [Entry(file: "ma_sf-03", caption: "Ferry Building, San Francisco, 1901", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2025662755/")!)],
        "sf-04": [Entry(file: "ma_sf-04", caption: "Palace of Fine Arts, San Francisco, postcard, 1913", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025662681/")!)],
        "sf-08": [Entry(file: "ma_sf-08", caption: "City Hall, San Francisco, postcard, 1922", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025662779/")!)],
        "sf-11": [Entry(file: "ma_sf-11", caption: "Golden Gate Bridge under construction, 1934", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/99403559/")!)],
        "sf-16": [Entry(file: "ma_sf-16", caption: "Japanese Tea Garden, Golden Gate Park, San Francisco, 1904", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2003681311/")!)],
        "sg_victoria_theatre": [Entry(file: "ma_sg_victoria_theatre", caption: "Victoria Theatre & Concert Hall, Singapore, postcard, ca. 1900", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:KITLV_-_33196_-_Victoria_Theatre_and_Memorial_Hall_in_Singapore_-_circa_1900.tif")!)],
        "stl-03": [Entry(file: "ma_stl-03", caption: "Grand Union Station, St. Louis, 1894", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2003681684/")!)],
        "stl-06": [Entry(file: "ma_stl-06", caption: "Anheuser-Busch Brewery Brew House, St. Louis, HABS photograph", credit: "Library of Congress, Historic American Buildings Survey", link: URL(string: "https://www.loc.gov/item/mo0926/")!)],
        "stl-09": [Entry(file: "ma_stl-09", caption: "Soldiers Memorial, St. Louis, postcard, ca. 1940", credit: "Tichnor Brothers · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Soldiers%27_Memorial._St._Louis._Mo_(63223).jpg")!)],
        "stl-11": [Entry(file: "ma_stl-11", caption: "Old Courthouse, St. Louis, 1902", credit: "Library of Congress, Detroit Publishing Co.", link: URL(string: "https://www.loc.gov/item/2003669789/")!)],
        "stl-12": [Entry(file: "ma_stl-12", caption: "Saint Louis Art Museum, Forest Park, ca. 1910", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Art_Museum,_Forest_Park,_St_Louis.jpg")!)],
        "stockholm-royal-palace": [Entry(file: "ma_stockholm-royal-palace", caption: "Royal Palace, Stockholm, postcard, ca. 1900", credit: "Fredrik Peterson, Boston · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Royal_Castle,_Stockholm,_postcard_early_19th_century.jpg")!)],
        "taipei-longshan-temple": [Entry(file: "ma_taipei-longshan-temple", caption: "Longshan Temple, Taipei, 1920s", credit: "Taihoku tourist postcard · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:1920_to_1929_the_Li%C3%B4ng-san_Temple_in_Taihoku.jpg")!)],
        "tlv_great_synagogue": [Entry(file: "ma_tlv_great_synagogue", caption: "Great Synagogue, Tel Aviv, 1930s", credit: "PikiWiki Israel · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:110275_tel_aviv_-_the_great_synagogue_PikiWiki_Israel.png")!), Entry(file: "ma_tlv_great_synagogue-2", caption: "Great Synagogue under construction, Tel Aviv, 1927", credit: "PikiWiki Israel · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:140677_tel_aviv_great_synagogue_PikiWiki_Israel.jpg")!)],
        "tlv_pagoda": [Entry(file: "ma_tlv_pagoda", caption: "Pagoda House, Tel Aviv, 1920s-30s postcard", credit: "PikiWiki Israel · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:109844_tel_aviv_-_pagoda_house_PikiWiki_Israel.png")!)],
        "tulsa_philcade_building": [Entry(file: "ma_tulsa_philcade_building", caption: "Philcade Building, Tulsa, 1930s-40s postcard", credit: "Tichnor Bros. · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Philcade_building,_Tulsa,_Okla_(62999).jpg")!)],
        "tz_house_of_wonders": [Entry(file: "ma_tz_house_of_wonders", caption: "House of Wonders, Zanzibar, 1907", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Sansibar_House_of_Wonders.jpg")!)],
        "tz_stone_town": [Entry(file: "ma_tz_stone_town", caption: "Stone Town, Zanzibar City, 1920", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Narrow_streets,_Zanzibar_City.png")!)],
        "uk_assembly_rooms": [Entry(file: "ma_uk_assembly_rooms", caption: "Bath Assembly Rooms, print, 1779", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_New_Rooms_at_Bath,_North_East_Somerset,_England.png")!)],
        "uk_guildhall": [Entry(file: "ma_uk_guildhall", caption: "Bath Guildhall on High Street, photochrom, ca. 1890-1900", credit: "Library of Congress, Photochrom Print Collection", link: URL(string: "https://www.loc.gov/item/2002696373/")!)],
        "uk_prior_park": [Entry(file: "ma_uk_prior_park", caption: "Prior Park and the Palladian Bridge, Bath, ca. 1900", credit: "Internet Archive Book Images · No known restrictions · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:The_Bishop%27s_school,_Prior_Park,_Bath_(1900)_(14597518290).jpg")!)],
        "uk_pulteney_bridge": [Entry(file: "ma_uk_pulteney_bridge", caption: "Pulteney Bridge, Bath, ca. 1902 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025704492/")!)],
        "uk_royal_crescent": [Entry(file: "ma_uk_royal_crescent", caption: "The Royal Crescent, Bath, ca. 1930 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025704488/")!)],
        "uk_victoria_art_gallery": [Entry(file: "ma_uk_victoria_art_gallery", caption: "Victoria Art Gallery, Bath, architect's illustration, 1898", credit: "J. M. Brydon · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Art_Gallery_and_Library,_Bath_01.jpg")!)],
        "valencia_plaza_de_toros": [Entry(file: "ma_valencia_plaza_de_toros", caption: "Plaza de Toros de Valencia, albumen print, ca. 1860", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/94512238/")!)],
        "vic-01": [Entry(file: "ma_vic-01", caption: "Parliament Buildings, Victoria BC, ca. 1905 postcard", credit: "Library of Congress, Prints and Photographs Division", link: URL(string: "https://www.loc.gov/item/2025703388/")!)],
        "vic-02": [Entry(file: "ma_vic-02", caption: "The Fairmont Empress, Victoria, ca. 1909", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Empress_Hotel,_Victoria,_British_Columbia,_between_1904_and_1914_(AL%2BCA_2361).jpg")!)],
        "yvr-01": [Entry(file: "ma_yvr-01", caption: "Marine Building, Vancouver, 1947", credit: "Major James Skitt Matthews, City of Vancouver Archives · Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Marine_Building_in_1947.jpg")!)],
        "zurich-fraumunster": [Entry(file: "ma_zurich-fraumunster", caption: "Fraumünster, Zurich, photochrom, ca. 1904", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Z%C3%BCrich._Stadthausquai_und_Fraum%C3%BCnster_-_Photochrom_-_ZB_Z%C3%BCrich_400002686.jpg")!)],
        "zurich-kunsthaus": [Entry(file: "ma_zurich-kunsthaus", caption: "Kunsthaus Zürich, Zurich, 1914", credit: "Public domain · Wikimedia Commons", link: URL(string: "https://commons.wikimedia.org/wiki/File:Kunsthaus_Z%C3%BCrich_1914_CH-NB_Photoglob-Wehrli_EAD-WEHR-26050-B.tiff")!)],
    ]
    // END morePhotos

    /// Every bundled source, oldest partnership first: a landmark's photos show in this order
    private static var allSources: [[String: [Entry]]] {
        [msu, detroit, wayneState, cleveland, chicago, newYork, paris, europe, commonsPhotos, photochrom, getty, worldPhotos, morePhotos]
    }

    /// The bundled photos for a building, or none
    static func photos(forBuildingID id: String, bundle: Bundle = .main) -> [HistoricImage] {
        allSources.flatMap { $0[id] ?? [] }.compactMap { entry in
            guard let url = bundle.url(forResource: entry.file, withExtension: "jpg") else { return nil }
            return HistoricImage(thumbnailURL: url, largeURL: url, caption: entry.caption,
                                 isDrawing: false, credit: entry.credit, itemURL: entry.link)
        }
    }

    /// Every building with a bundled historic photo, sorted (the widget's Landmark of the day picks from these)
    static var buildingIDs: [String] {
        Array(Set(allSources.flatMap(\.keys))).sorted()
    }

    /// The first bundled photo's file, caption and credit, without building a `HistoricImage`
    static func firstPhoto(forBuildingID id: String, bundle: Bundle = .main) -> (url: URL, caption: String, credit: String)? {
        for entry in allSources.flatMap({ $0[id] ?? [] }) {
            if let url = bundle.url(forResource: entry.file, withExtension: "jpg") {
                return (url, entry.caption, entry.credit)
            }
        }
        return nil
    }

    /// Whether a building has a bundled historic photo. A dictionary lookup only, no file access.
    static func hasPhotos(forBuildingID id: String) -> Bool {
        allSources.contains { $0[id] != nil }
    }

    /// How many landmarks got a photo from the Nov 2026 batches (for tests)
    static var morePhotosCount: Int { morePhotos.count }
    /// How many image files those landmarks have (some have two)
    static var morePhotosFileCount: Int { morePhotos.values.reduce(0) { $0 + $1.count } }

    /// How many MSU buildings have bundled photos (for tests)
    static var buildingCount: Int { msu.count }
    /// How many Detroit landmarks have bundled photos (for tests)
    static var detroitBuildingCount: Int { detroit.count }
    /// How many Wayne State buildings have a bundled Reuther Library photo (for tests)
    static var wayneStateBuildingCount: Int { wayneState.count }
    /// How many Cleveland landmarks have bundled photos (for tests)
    static var clevelandBuildingCount: Int { cleveland.count }
    /// How many Chicago landmarks have a bundled Library of Congress photo (for tests)
    static var chicagoBuildingCount: Int { chicago.count }
    /// How many New York landmarks have bundled photos (for tests)
    static var newYorkBuildingCount: Int { newYork.count }
    /// How many Paris landmarks have bundled photos (for tests)
    static var parisBuildingCount: Int { paris.count }
    /// How many landmarks have a bundled Europeana or Rijksmuseum image (for tests)
    static var europeBuildingCount: Int { europe.count }
    /// How many landmarks have a bundled Wikimedia Commons image (for tests)
    static var commonsBuildingCount: Int { commonsPhotos.count }
    /// Bundled image counts for the Photochrom, Getty and world-Commons sources (for tests)
    static var photochromCount: Int { photochrom.count }
    static var gettyCount: Int { getty.count }
    static var worldPhotosCount: Int { worldPhotos.count }
}
