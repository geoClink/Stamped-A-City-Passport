//
//  LandmarkText.swift
//  Stamped! A City Passport
//
//  Landmark descriptions and styles in the visitor's language, from
//  {lang}.lproj/LandmarkText.json (made by tools/translate_landmarks.py).
//
//  Building itself stays English on purpose: Listen plays English recordings matched to the
//  exact English text, and Ask the building is given English facts. Only screens that show
//  the text use `displayDescription` / `displayStyle`, which fall back to English.
//

import Foundation

enum LandmarkTextStore {
    struct Entry: Decodable {
        let description: String?
        let buildingStyle: String?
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
