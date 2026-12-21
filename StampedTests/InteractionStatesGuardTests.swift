//
//  InteractionStatesGuardTests.swift
//  StampedTests
//
//  The grid and interaction-states passes (2026-12-21), kept from slipping back:
//  - spacing sits on the 4-point grid
//  - every DS button style shows pressed, hover, keyboard focus and disabled the same way
//  - tappable views are real buttons (`dsButton`), not tap gestures, so they get those states,
//    keyboard focus and VoiceOver's button trait; the few gestures left say why below
//

import XCTest
@testable import Stamped_

final class InteractionStatesGuardTests: XCTestCase {

    /// Every spacing step is a multiple of 4, except the two optical nudges inside text blocks
    func testSpacingIsOnTheFourPointGrid() {
        let steps: [(String, CGFloat)] = [
            ("xs", DS.Space.xs), ("s", DS.Space.s), ("m", DS.Space.m), ("l", DS.Space.l),
            ("gutter", DS.Space.gutter), ("xl", DS.Space.xl), ("xlPlus", DS.Space.xlPlus),
            ("section", DS.Space.section), ("hero", DS.Space.hero), ("xxxl", DS.Space.xxxl),
            ("rowIndent", DS.Space.rowIndent), ("page", DS.Space.page),
        ]
        for (name, value) in steps {
            XCTAssertEqual(value.truncatingRemainder(dividingBy: 4), 0, "DS.Space.\(name) (\(value)) is off the 4-point grid")
        }
    }

    /// One content width and one reading width, and the reading one is the narrower
    func testContentWidths() {
        XCTAssertLessThan(DS.Size.readingMax, DS.Size.contentMax)
        XCTAssertGreaterThanOrEqual(DS.Size.rowMin, DS.Size.tapTarget)
    }

    /// The state looks are visible: pressed and hover fade, disabled fades further
    func testStateOpacitiesAreDistinct() {
        XCTAssertLessThan(DS.Opacity.disabled, DS.Opacity.pressed)
        XCTAssertLessThan(DS.Opacity.pressed, DS.Opacity.hovered)
        XCTAssertLessThan(DS.Opacity.hovered, 1)
    }

    // MARK: - Source checks

    private var repo: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    private func source(_ relativePath: String) throws -> String {
        let url = repo.appendingPathComponent(relativePath)
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            // Like DesignTokenGuardTests: the simulator may not be allowed to read the Mac's Documents folder
            throw XCTSkip("Can't read \(relativePath); run scripts/check_design_tokens.py instead")
        }
        return text
    }

    /// Each ButtonStyle in Design.swift hands its states to `dsInteractionStates`
    func testEveryDSButtonStyleHasInteractionStates() throws {
        let design = try source("Stamped! A City Passport/Models/Design.swift")
        let styles = design.components(separatedBy: "\nstruct ").dropFirst()
            .filter { $0.contains(": ButtonStyle {") }
        XCTAssertGreaterThanOrEqual(styles.count, 4)
        for style in styles {
            let name = style.prefix(while: { $0 != ":" })
            let body = style.components(separatedBy: "\n}\n").first ?? ""
            XCTAssertTrue(body.contains("dsInteractionStates"), "\(name) doesn't use dsInteractionStates")
        }
    }

    /// File → how many tap gestures it may keep, and why. Anything else that can be tapped is a Button.
    private let allowedTapGestures: [String: (count: Int, reason: String)] = [
        "WorldMapView/WorldMapView.swift": (3, "map pins and clusters (labelled with the button trait), and the map background"),
        "TripPlanner/TripRouteMap.swift": (1, "map cluster bubble (labelled with the button trait)"),
        "CityDetailView/CityMapView.swift": (4, "map pins and clusters, and the Look Around preview layer over Apple's view"),
        "CityListView/CityListView-ViewModel.swift": (2, "city row wraps a hidden NavigationLink; the hint's dimmed backdrop"),
        "CityDetailView/Components/travelInfoSection.swift": (1, "tapping outside the converter closes the keyboard"),
    ]

    /// File → how many plain spinners it may keep, and why. Content that loads shows a skeleton
    /// (`DSLoadingRow(layout:)`, `DSSkeletonBlock`) shaped like the real layout instead.
    private let allowedSpinners: [String: (count: Int, reason: String)] = [
        "Models/Design.swift": (1, "dsLoading: the spinner for a short action on a button"),
        "ScanCapture/ScanBuildingView.swift": (1, "uploading a scan: an action with its own status text"),
        "CityExplore/CityExploreView.swift": (1, "status pill over the 3D scene while it loads"),
        "Itinerary/CityItineraryView.swift": (1, "small Apple Intelligence badge while the stops are already shown"),
    ]

    func testLoadingContentUsesSkeletons() throws {
        let app = repo.appendingPathComponent("Stamped! A City Passport")
        _ = try source("Stamped! A City Passport/Models/Design.swift")
        guard let files = FileManager.default.enumerator(at: app, includingPropertiesForKeys: nil) else { return }
        var problems: [String] = []
        for case let url as URL in files where url.pathExtension == "swift" {
            let path = url.path.replacingOccurrences(of: app.path + "/", with: "")
            let text = try String(contentsOf: url, encoding: .utf8)
            let count = text.components(separatedBy: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") && $0.contains("ProgressView()") }
                .count
            let allowed = allowedSpinners[path]?.count ?? 0
            if count > allowed {
                problems.append("\(path): \(count) spinners (allowed \(allowed)); use a DS skeleton for loading content")
            }
        }
        XCTAssertTrue(problems.isEmpty, problems.joined(separator: "\n"))
    }

    func testTappableViewsAreButtons() throws {
        let app = repo.appendingPathComponent("Stamped! A City Passport")
        _ = try source("Stamped! A City Passport/Models/Design.swift")
        guard let files = FileManager.default.enumerator(at: app, includingPropertiesForKeys: nil) else { return }
        var problems: [String] = []
        for case let url as URL in files where url.pathExtension == "swift" {
            let path = url.path.replacingOccurrences(of: app.path + "/", with: "")
            let text = try String(contentsOf: url, encoding: .utf8)
            let count = text.components(separatedBy: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") && $0.contains(".onTapGesture") }
                .count
            let allowed = allowedTapGestures[path]?.count ?? 0
            if count > allowed {
                problems.append("\(path): \(count) onTapGesture (allowed \(allowed)); use .dsButton { } instead")
            }
        }
        XCTAssertTrue(problems.isEmpty, problems.joined(separator: "\n"))
    }
}
