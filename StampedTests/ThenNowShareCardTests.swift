//
//  ThenNowShareCardTests.swift
//  StampedTests
//
//  The Then & Now share card must keep each photo's credit: today's comes from the
//  Commons file page that a Wikipedia photo URL points to.
//

import XCTest
@testable import Stamped_

final class ThenNowShareCardTests: XCTestCase {
    func testThumbnailURLGivesCommonsFile() throws {
        let url = URL(string: "https://upload.wikimedia.org/wikipedia/commons/thumb/a/ab/Guardian%20Building.jpg/960px-Guardian%20Building.jpg")!
        let file = try XCTUnwrap(ThenNowToday.fileTitle(for: url))
        XCTAssertEqual(file.host, "commons.wikimedia.org")
        XCTAssertEqual(file.name, "Guardian Building.jpg")
    }

    func testNewThumbnailHostToo() throws {
        let url = URL(string: "https://thumb.wikimedia.org/wikipedia/commons/thumb/8/84/Guardian_Building_2025.jpg/1280px-Guardian_Building_2025.jpg?utm_source=en.wikipedia.org")!
        XCTAssertEqual(try XCTUnwrap(ThenNowToday.fileTitle(for: url)).name, "Guardian_Building_2025.jpg")
    }

    func testOriginalURLGivesLocalWikiFile() throws {
        let url = URL(string: "https://upload.wikimedia.org/wikipedia/en/c/cd/Some_photo.jpg")!
        let file = try XCTUnwrap(ThenNowToday.fileTitle(for: url))
        XCTAssertEqual(file.host, "en.wikipedia.org")
        XCTAssertEqual(file.name, "Some_photo.jpg")
    }

    func testOtherHostsHaveNoFile() {
        XCTAssertNil(ThenNowToday.fileTitle(for: URL(fileURLWithPath: "/tmp/photo.jpg")))
    }

    func testCreditNeedsAFreeLicence() {
        typealias Value = ThenNowToday.MetadataResponse.Value
        XCTAssertEqual(ThenNowToday.credit(from: ["Artist": Value(value: "<a href=\"x\">Ziko</a>"),
                                                  "LicenseShortName": Value(value: "CC BY-SA 4.0")]),
                       "Ziko · CC BY-SA 4.0 · Wikimedia Commons")
        XCTAssertNil(ThenNowToday.credit(from: ["LicenseShortName": Value(value: "Fair use"),
                                                "NonFree": Value(value: "true")]))
        XCTAssertNil(ThenNowToday.credit(from: ["Artist": Value(value: "Someone")]))
    }

    func testYearFromCaption() {
        XCTAssertEqual(ThenNowCard.year(in: "Cowles House, ca. 1920"), "ca. 1920")
        XCTAssertEqual(ThenNowCard.year(in: "Woolworth Building under construction, July 1912"), "1912")
        XCTAssertNil(ThenNowCard.year(in: "Construction of the Eiffel Tower"))
    }
}
