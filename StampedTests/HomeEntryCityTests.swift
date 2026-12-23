//
//  HomeEntryCityTests.swift
//  StampedTests
//
//  The home card's "Continue in <city>". 2.28 started saving the last city opened, so
//  someone updating with stamps had none saved and was told to "pick your first city".
//  They must get the city of their latest stamp instead.
//

import XCTest
@testable import Stamped_

@MainActor
final class HomeEntryCityTests: XCTestCase {
    private var cities: [CityLocation.City] { CityLocation.City.allCases }

    private func firstBuilding(of name: String) throws -> String {
        let city = try XCTUnwrap(CityLocation.City(rawValue: name))
        return try XCTUnwrap(city.buildings.first).id
    }

    func testNewVisitorGetsNoCity() {
        XCTAssertNil(HomeEntryCard.entryCity(lastCityName: "", cities: cities, visitedIDs: [], visitDates: [:]))
    }

    func testSavedLastCityWins() throws {
        let chicago = try firstBuilding(of: "Chicago")
        let city = HomeEntryCard.entryCity(lastCityName: "Vienna", cities: cities,
                                           visitedIDs: [chicago], visitDates: [chicago: Date()])
        XCTAssertEqual(city?.name, "Vienna")
    }

    func testUpdatingUserWithStampsGetsLatestStampCity() throws {
        let chicago = try firstBuilding(of: "Chicago")
        let vienna = try firstBuilding(of: "Vienna")
        let city = HomeEntryCard.entryCity(
            lastCityName: "", cities: cities, visitedIDs: [chicago, vienna],
            visitDates: [chicago: Date(timeIntervalSince1970: 1_000), vienna: Date(timeIntervalSince1970: 2_000)])
        XCTAssertEqual(city?.name, "Vienna")
    }

    func testStampsWithoutDatesStillGetACity() throws {
        let chicago = try firstBuilding(of: "Chicago")
        let city = HomeEntryCard.entryCity(lastCityName: "", cities: cities, visitedIDs: [chicago], visitDates: [:])
        XCTAssertEqual(city?.name, "Chicago")
    }
}
