//
//  LandmarkText.swift
//  Stamped! A City Passport
//
//  Landmark descriptions and styles in the visitor's language, from
//  {lang}.lproj/LandmarkText.json, and landmark and city names, from LandmarkText.json and
//  {lang}.lproj/CityNames.strings (both made by tools/translate_landmarks.py).
//
//  Building itself stays English on purpose: Listen plays English recordings matched to the
//  exact English text, and Ask the building is given English facts. Only screens that show
//  the text use `displayName` / `displayDescription` / `displayStyle`, which fall back to English.
//  Search matches both the English and the translated names.
//

import Foundation

enum LandmarkTextStore {
    struct Entry: Decodable {
        let description: String?
        let buildingStyle: String?
        /// The name in this language, when it differs from the English
        var name: String? = nil
        /// The English name `name` was made from (a renamed landmark shows English until retranslated)
        var nameOf: String? = nil
    }

    private static var cache: [String: Entry]?

    static var entries: [String: Entry] {
        if let cache { return cache }
        let loaded = load(for: Bundle.main.preferredLocalizations)
        cache = loaded
        return loaded
    }

    /// The file for the app's current language ("pt-BR" also finds pt.lproj).
    /// English has no file: the registry is the English text.
    static func load(for localizations: [String], in bundle: Bundle = .main) -> [String: Entry] {
        guard let language = localizations.first, !language.hasPrefix("en") else { return [:] }
        var folders = ["\(language).lproj"]
        if let base = language.split(separator: "-").first, String(base) != language {
            folders.append("\(base).lproj")
        }
        for folder in folders {
            guard let url = bundle.url(forResource: "LandmarkText", withExtension: "json", subdirectory: folder),
                  let data = try? Data(contentsOf: url),
                  let decoded = try? JSONDecoder().decode([String: Entry].self, from: data) else { continue }
            return decoded
        }
        return [:]
    }
}

extension Building {
    /// The description in the visitor's language, or English
    var displayDescription: String {
        LandmarkTextStore.entries[id]?.description ?? description
    }

    /// The style in the visitor's language, or English; nil when the style isn't known
    var displayStyle: String? {
        guard let style = knownStyle else { return nil }
        return LandmarkTextStore.entries[id]?.buildingStyle ?? style
    }
}

extension Building {
    /// The name in the visitor's language ("バタシー発電所"), or the English name
    var displayName: String {
        guard let entry = LandmarkTextStore.entries[id], entry.nameOf == name, let local = entry.name else { return name }
        return local
    }
}

extension CityLocation.City {
    /// The city, region or university name in the visitor's language ("ロンドン", "München"),
    /// or the English name. `name` stays English: it's also the city's key in saved data.
    var displayName: String {
        Bundle.main.localizedString(forKey: rawValue, value: rawValue, table: "CityNames")
    }
}
