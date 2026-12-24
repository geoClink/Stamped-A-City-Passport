//
//  StandardsGuardTests.swift
//  StampedTests
//
//  Section 8 standards (2026-12-21), kept from slipping back:
//  - copy: no "!" in interface text (the "Stamped!" brand mark aside), no hype words, in every language
//  - translations: every shipped language has the same keys
//  - privacy: the manifest declares the 3D scans people upload to the public iCloud database
//  - error tracking: crash reports (CrashReports.swift) hold no personal data and are declared as not linked
//  Source scans (interface text in Swift, outside services named on the privacy page) are in
//  scripts/check_standards.py, because simulator tests can't read the source folder
//

import XCTest
@testable import Stamped_

final class StandardsGuardTests: XCTestCase {

    private static let languages = ["en", "de", "es", "fr", "it", "ja", "ko", "pt", "zh-Hans"]
    private static let hypeWords = ["amazing", "awesome", "incredible", "ultimate", "revolutionary", "world-class",
                                    "seamless", "effortless", "exclusive", "unbelievable", "game-changer", "best-ever"]

    // MARK: - Strings files

    /// Reads the strings table as built into the app (the simulator can't read the source folder)
    private func strings(_ lang: String, _ table: String = "Localizable") throws -> [String: String] {
        guard let url = Bundle.main.url(forResource: table, withExtension: "strings", subdirectory: nil, localization: lang) else {
            if table == "Localizable" { XCTFail("No \(table).strings for \(lang) in the app") }
            return [:]
        }
        return NSDictionary(contentsOf: url) as? [String: String] ?? [:]
    }

    /// Text with the brand mark taken out, so only real exclamation marks are left
    private func withoutBrand(_ s: String) -> String {
        s.replacingOccurrences(of: "Stamped!", with: "", options: .caseInsensitive)
    }

    func testNoExclamationMarksInAnyLanguage() throws {
        for lang in Self.languages {
            for table in ["Localizable", "InfoPlist"] {
                for (key, value) in try strings(lang, table) where withoutBrand(value).contains(where: { "!！¡".contains($0) }) {
                    XCTFail("\(lang)/\(table): \"\(key)\" = \"\(value)\" has an exclamation mark")
                }
            }
        }
    }

    func testNoHypeWordsInEnglish() throws {
        for (key, value) in try strings("en") {
            for word in Self.hypeWords where value.range(of: "\\b\(word)\\b", options: [.regularExpression, .caseInsensitive]) != nil {
                XCTFail("en: \"\(key)\" uses the hype word \"\(word)\"")
            }
        }
    }

    /// English keeps only the keys whose text differs from the key; every other language has them all
    func testEveryLanguageHasEveryKey() throws {
        let english = Set(try strings("en").keys)
        let reference = Set(try strings("de").keys)
        XCTAssertTrue(english.isSubset(of: reference), "Missing in de: \(english.subtracting(reference).sorted().prefix(10))")
        for lang in Self.languages where lang != "en" && lang != "de" {
            let keys = Set(try strings(lang).keys)
            XCTAssertEqual(keys.subtracting(reference).sorted(), [], "\(lang) has keys de doesn't")
            XCTAssertEqual(reference.subtracting(keys).sorted(), [], "\(lang) is missing keys")
        }
    }

    func testFormatPlaceholdersMatchInEveryLanguage() throws {
        let placeholder = try NSRegularExpression(pattern: #"%(?:\d\$)?(?:@|lld|ld|d|f|\.\df)"#)
        func count(_ s: String) -> Int { placeholder.numberOfMatches(in: s, range: NSRange(s.startIndex..., in: s)) }
        let english = try strings("en")
        for lang in Self.languages where lang != "en" {
            for (key, value) in try strings(lang) {
                // Keys with no English entry carry their English in code (defaultValue), so skip them
                guard let source = english[key] ?? (key.contains("%") ? key : nil) else { continue }
                if count(source) != count(value) { XCTFail("\(lang): \"\(key)\" has \(count(value)) placeholders, English has \(count(source))") }
            }
        }
    }

    // MARK: - Privacy (outside services on the privacy page: scripts/check_standards.py)

    func testPrivacyManifestDeclaresUploadedScans() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any]
        let types = (plist?["NSPrivacyCollectedDataTypes"] as? [[String: Any]] ?? []).compactMap { $0["NSPrivacyCollectedDataType"] as? String }
        XCTAssertTrue(types.contains("NSPrivacyCollectedDataTypeOtherUserContent"), "3D scans are uploaded to the public iCloud database")
        XCTAssertFalse(types.contains("NSPrivacyCollectedDataTypePreciseLocation"),
                       "The person's location is only used on the device; if that ever changes, update the manifest, App Privacy and the privacy page together")
        XCTAssertEqual(plist?["NSPrivacyTracking"] as? Bool, false)
    }

    // MARK: - Error tracking

    func testCrashReportsScrubEmailsAndTokens() {
        let text = CrashReports.scrub("pat@example.com token=abc123 Bearer xyz eyJhbGciOi.eyJzdWIi.sig 3f2b8c1e-1d2a-4b3c-9d8e-7f6a5b4c3d2e sk_live_12345")
        for leak in ["pat@example.com", "abc123", "xyz", "eyJhbGciOi", "3f2b8c1e", "sk_live_12345"] {
            XCTAssertFalse(text.contains(leak), "\(leak) left in: \(text)")
        }
        XCTAssertEqual(CrashReports.scrub("Landmark not found"), "Landmark not found")
    }

    func testCrashReportsStayOffWithoutAKey() {
        XCTAssertNil(CrashReports.configuredDSN(["SentryDSN": ""]))
        XCTAssertNil(CrashReports.configuredDSN([:]))
        XCTAssertNotNil(CrashReports.configuredDSN(["SentryDSN": "https://k@o1.ingest.us.sentry.io/2"]))
        XCTAssertFalse(CrashReports.isRunning, "Nothing starts under tests")
    }

    func testPrivacyManifestDeclaresCrashReportsNotLinked() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any]
        let collected = plist?["NSPrivacyCollectedDataTypes"] as? [[String: Any]] ?? []
        for type in ["NSPrivacyCollectedDataTypeCrashData", "NSPrivacyCollectedDataTypeOtherDiagnosticData"] {
            let entry = collected.first { $0["NSPrivacyCollectedDataType"] as? String == type }
            XCTAssertNotNil(entry, "\(type) declared")
            XCTAssertEqual(entry?["NSPrivacyCollectedDataTypeLinked"] as? Bool, false, "\(type) not linked")
            XCTAssertEqual(entry?["NSPrivacyCollectedDataTypeTracking"] as? Bool, false, "\(type) not for tracking")
        }
    }
}
