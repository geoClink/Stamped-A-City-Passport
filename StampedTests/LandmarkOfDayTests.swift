//
//  LandmarkOfDayTests.swift
//  StampedTests
//
//  The Landmark of the day widget: the same landmark all day, every landmark before any
//  repeats, and a link that opens the landmark in its city.
//

import XCTest
@testable import Stamped_

final class LandmarkOfDayTests: XCTestCase {
    func testPickWalksEveryLandmarkBeforeRepeating() {
        for count in [1, 2, 7, 600, 623, 7919] {
            let picks = (0..<count).map { LandmarkOfDayStore.pickIndex(dayNumber: $0, count: count) }
            XCTAssertEqual(Set(picks).count, count, "count \(count)")
        }
        XCTAssertEqual(LandmarkOfDayStore.pickIndex(dayNumber: -3, count: 10),
                       LandmarkOfDayStore.pickIndex(dayNumber: 7, count: 10))
    }

    func testSameLandmarkAllDay() throws {
        let candidates = LandmarkOfDayWriter.candidates()
        XCTAssertGreaterThan(candidates.count, 100)
        let morning = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2027, month: 3, day: 5, hour: 1)))
        let evening = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2027, month: 3, day: 5, hour: 23)))
        let nextDay = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: 1, to: morning))
        let pick = LandmarkOfDayWriter.pick(for: morning, from: candidates)?.building.id
        XCTAssertEqual(pick, LandmarkOfDayWriter.pick(for: evening, from: candidates)?.building.id)
        XCTAssertNotEqual(pick, LandmarkOfDayWriter.pick(for: nextDay, from: candidates)?.building.id)
        // Every pick has a bundled photo to draw the thumbnail from
        XCTAssertNotNil(CampusArchivePhotos.firstPhoto(forBuildingID: try XCTUnwrap(pick)))
    }

    func testScheduleFallsBackToLatestDay() {
        func day(_ key: String) -> LandmarkOfDay {
            LandmarkOfDay(day: key, buildingID: key, name: "", cityName: "", thenYear: nil, credit: "", thumbnail: "")
        }
        let days = [day("2027-01-01"), day("2027-01-02")]
        let later = Calendar.current.date(from: DateComponents(year: 2027, month: 2, day: 1))!
        XCTAssertEqual(LandmarkOfDayStore.entry(for: later, in: days)?.day, "2027-01-02")
        let first = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 15))!
        XCTAssertEqual(LandmarkOfDayStore.entry(for: first, in: days)?.day, "2027-01-01")
    }

    func testWidgetLinkOpensLandmarkInItsCity() throws {
        let url = try XCTUnwrap(LandmarkOfDayStore.landmarkURL(buildingID: "detroit_guardian"))
        XCTAssertEqual(url.absoluteString, "stamped://landmark/detroit_guardian")
        let request = try XCTUnwrap(WebLinkRouter.landmark(from: url))
        XCTAssertEqual(request.buildingID, "detroit_guardian")
        XCTAssertEqual(request.city, .detroit)
        XCTAssertNil(WebLinkRouter.landmark(from: URL(string: "stamped://landmark/not_a_landmark")!))
        XCTAssertNil(WebLinkRouter.landmark(from: URL(string: "stamped://city/Detroit")!))
    }
}
