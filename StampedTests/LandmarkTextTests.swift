//
//  LandmarkTextTests.swift
//  StampedTests
//
//  Checks the translated landmark text ({lang}.lproj/LandmarkText.json, made by
//  tools/translate_landmarks.py): every file loads, names real landmarks, and was
//  translated from the English text the registry has now. A stale entry means the
//  English changed after translation: rerun the script for that language.
//

import CryptoKit
import XCTest
@testable import Stamped_

final class LandmarkTextTests: XCTestCase {

    private struct Entry: Decodable {
        let description: String?
        let buildingStyle: String?
        let source: String
        let name: String?
        let nameOf: String?
    }

    private let languages = ["de", "es", "fr", "it", "ja", "ko", "pt", "zh-Hans"]

    /// The same short hash the script writes: SHA-1 of description + "␞" + style, 12 hex digits
    private func sourceHash(_ building: Building) -> String {
        let digest = Insecure.SHA1.hash(data: Data((building.description + "\u{241E}" + building.buildingStyle).utf8))
        return String(digest.map { String(format: "%02x", $0) }.joined().prefix(12))
    }

    private func file(for language: String) throws -> [String: Entry]? {
        let url = Bundle.main.bundleURL.appendingPathComponent("\(language).lproj/LandmarkText.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode([String: Entry].self, from: Data(contentsOf: url))
    }

    func testFilesNameRealLandmarksAndAreCurrent() throws {
        let buildings = Dictionary(BuildingRegistry.data.values.flatMap { $0 }.map { ($0.id, $0) },
                                   uniquingKeysWith: { first, _ in first })
        var checked = 0
        for language in languages {
            guard let entries = try file(for: language) else { continue }
            checked += 1
            for (id, entry) in entries {
                guard let building = buildings[id] else {
                    XCTFail("\(language): \(id) isn't in the registry"); continue
                }
                XCTAssertEqual(entry.source, sourceHash(building),
                               "\(language): \(id) was translated from older English; rerun tools/translate_landmarks.py \(language)")
                XCTAssertFalse(entry.description?.isEmpty ?? false, "\(language): \(id) has an empty description")
                if let name = entry.name {
                    XCTAssertFalse(name.isEmpty, "\(language): \(id) has an empty name")
                    XCTAssertEqual(entry.nameOf, building.name,
                                   "\(language): \(id)'s name was made from an older English name; rerun the script")
                }
                if building.knownStyle == nil {
                    XCTAssertNil(entry.buildingStyle, "\(language): \(id) translates a style the app hides")
                }
            }
        }
        XCTAssertGreaterThan(checked, 0, "No LandmarkText.json found; German should have one")
    }

    /// Every language names every city, and only real cities (a key that's no longer a
    /// City case would never be shown, and a missing one shows the English name)
    func testEveryLanguageNamesEveryCity() throws {
        let cities = Set(CityLocation.City.allCases.map(\.rawValue))
        for language in languages {
            let url = Bundle.main.bundleURL.appendingPathComponent("\(language).lproj/CityNames.strings")
            let names = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String],
                                      "\(language) has no CityNames.strings; run tools/translate_landmarks.py \(language)")
            XCTAssertEqual(Set(names.keys).subtracting(cities), [], "\(language): names for cities the app doesn't have")
            XCTAssertEqual(cities.subtracting(names.keys), [], "\(language): cities without a name")
            XCTAssertFalse(names.values.contains(""), "\(language): an empty city name")
        }
    }

    func testGermanOverridesAndEnglishFallsBack() throws {
        let german = LandmarkTextStore.load(for: ["de"])
        XCTAssertNotNil(german["nyc_the_belnord"]?.description)
        // English, and a language with no file, give nothing to overlay
        XCTAssertTrue(LandmarkTextStore.load(for: ["en"]).isEmpty)
        XCTAssertTrue(LandmarkTextStore.load(for: ["xx"]).isEmpty)
        // "de-AT" finds de.lproj
        XCTAssertFalse(LandmarkTextStore.load(for: ["de-AT"]).isEmpty)
    }
}
