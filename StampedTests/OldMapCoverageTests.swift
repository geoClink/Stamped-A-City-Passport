//
//  OldMapCoverageTests.swift
//  StampedTests
//
//  Then & Now and the Time Walk are left out where OpenHistoricalMap has nothing to draw.
//

import XCTest
@testable import Stamped_

final class OldMapCoverageTests: XCTestCase {
    func testEveryListedPlaceIsACityOrCampus() {
        for name in HistoricMap.placesWithoutOldMap {
            XCTAssertNotNil(CityLocation.City(rawValue: name), "\(name) isn't a city or campus name")
        }
    }

    func testWellMappedCitiesKeepTheOldMap() {
        for name in ["Detroit", "Tokyo", "London", "Chicago", "Paris"] {
            XCTAssertTrue(HistoricMap.hasOldMap(name), name)
        }
        XCTAssertFalse(HistoricMap.hasOldMap("Montreal"))
    }
}
