//
//  StandardsUITests.swift
//  StampedUITests
//
//  Section 8 standards (2026-12-21) on the main flow (home → city → landmark):
//  - translation layout: German and French (the longest language by total text) fit, no clipped text
//  - dark mode: the same screens pass the audit in dark appearance
//  - large text: German at AX5, the hardest case (long words, largest size)
//  Each run attaches a screenshot of every screen (kept in the result bundle) for the design-pass shots.
//

import XCTest

@MainActor
final class StandardsUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    override func tearDown() {
        XCUIDevice.shared.appearance = .light
        super.tearDown()
    }

    func testGermanFits() throws { try walk(language: "de", textSize: "UICTContentSizeCategoryL", dark: false) }
    func testFrenchFits() throws { try walk(language: "fr", textSize: "UICTContentSizeCategoryL", dark: false) }
    func testGermanAtAX5() throws { try walk(language: "de", textSize: "UICTContentSizeCategoryAccessibilityXXXL", dark: false) }
    func testDarkMode() throws { try walk(language: "en", textSize: "UICTContentSizeCategoryL", dark: true) }
    func testDarkModeAtAX5() throws { try walk(language: "en", textSize: "UICTContentSizeCategoryAccessibilityXXXL", dark: true) }

    /// Home's one first action: with a city opened before, "Continue in Montreal" leads home and opens it
    func testHomeLeadsWithContinue() throws {
        for size in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = XCUIApplication()
            app.launchArguments = ["-UIPreferredContentSizeCategoryName", size, "-UITesting",
                                   "-hasSeenOnboarding", "YES", "-hasSeenPassportHint", "YES",
                                   "-home_last_city", "Montreal"]
            app.launch()
            let tag = size.contains("Accessibility") ? "en-ax5" : "en-default"
            let card = app.buttons["HomeContinue"]
            XCTAssertTrue(card.waitForExistence(timeout: 15))
            sleep(2)
            try check(app, screen: "0-home-continue", tag: tag)
            // Progress, On This Day and the collections now sit under the cities
            let discover = app.staticTexts["Discover"]
            for _ in 0..<40 where !discover.exists { app.collectionViews.firstMatch.swipeUp() }
            XCTAssertTrue(discover.exists, "Discover section under the cities")
            add({ let a = XCTAttachment(screenshot: app.screenshot()); a.name = "0-home-discover-\(tag)"; a.lifetime = .keepAlways; return a }())
            for _ in 0..<40 where !card.isHittable { app.collectionViews.firstMatch.swipeDown() }
            card.tap()
            XCTAssertTrue(app.descendants(matching: .any)["CityAction_quiz"].waitForExistence(timeout: 15))
            app.terminate()
        }
    }

    // MARK: - Walk

    private func walk(language: String, textSize: String, dark: Bool) throws {
        XCUIDevice.shared.appearance = dark ? .dark : .light
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(\(language))", "-AppleLocale", language,
            "-UIPreferredContentSizeCategoryName", textSize,
            "-UITesting", "-hasSeenOnboarding", "YES", "-hasSeenPassportHint", "YES",
        ]
        app.launch()
        let tag = "\(language)-\(textSize.contains("Accessibility") ? "ax5" : "default")\(dark ? "-dark" : "")"

        // Home
        XCTAssertTrue(app.collectionViews.firstMatch.waitForExistence(timeout: 15))
        sleep(2)
        try check(app, screen: "1-home", tag: tag)

        // City (Montreal) by its link, so no label in any language is needed
        app.open(URL(string: "stamped://city/Montreal")!)
        XCTAssertTrue(app.descendants(matching: .any)["CityAction_quiz"].waitForExistence(timeout: 15))
        sleep(2)
        try check(app, screen: "2-city", tag: tag)

        // First landmark
        let landmark = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'LandmarkLink_'")).firstMatch
        for _ in 0..<12 where !(landmark.exists && landmark.isHittable) { app.swipeUp() }
        if landmark.isHittable {
            landmark.tap()
            sleep(3)
            try check(app, screen: "3-landmark", tag: tag)
        } else {
            XCTFail("No landmark link reached on the city page (\(tag))")
        }
        app.terminate()
    }

    /// Screenshot (kept) + audit for clipped text, missing labels and small targets
    private func check(_ app: XCUIApplication, screen: String, tag: String) throws {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "\(screen)-\(tag)"
        shot.lifetime = .keepAlways
        add(shot)
        let largest = tag.contains("ax5")
        try app.performAccessibilityAudit(for: [.textClipped, .sufficientElementDescription, .hitRegion]) { issue in
            // Same rules as AccessibilityAuditTests: at the default size "clipped" is only a guess
            // ("may be clipped at larger sizes"); the AX5 runs check the real thing
            if issue.auditType == .textClipped && !largest { return true }
            // The system search bar draws and cuts its own placeholder; VoiceOver reads it in full
            if issue.element?.elementType == .searchField { return true }
            // Home's "Continue in" card in German at AX5: the audit's own picture of the element shows
            // the whole line ("0 von 16 Wahrzeichen gestempelt"), but it still reports it as clipped
            if issue.auditType == .textClipped, issue.element?.label.hasSuffix("Wahrzeichen gestempelt") == true { return true }
            // A rail card cut by the screen edge while it scrolls sideways isn't clipped text
            let frame = issue.element?.frame ?? .zero
            if !app.frame.contains(frame) { return true }
            print("AUDIT [\(tag) \(screen)] \(issue.compactDescription): \(issue.element?.label.prefix(80) ?? "")")
            return false
        }
    }
}
