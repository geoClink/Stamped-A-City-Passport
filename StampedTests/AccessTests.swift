//
//  AccessTests.swift
//  StampedTests
//
//  Standard 15 (access). Stamped has no accounts, no server of its own and no roles: trips, stamps and lists
//  stay on the device and in the person's own iCloud (key-value store), which Apple keeps to their Apple ID.
//  The one place people could reach each other's data is the shared 3D building scans in the public iCloud
//  database, and that is switched off (BuildingScanService.isEnabled). These tests hold it off: no scan is
//  fetched and none is uploaded while it is off, whatever screen asks.
//  Before switching scans back on: set the BuildingScan record type's roles in the CloudKit console so only
//  the creator can change or delete a scan (and add reporting and blocking, which Apple requires for shared
//  content), then replace these tests with ones for those rules.
//

import XCTest
@testable import Stamped_

@MainActor
final class AccessTests: XCTestCase {

    func testSharedScansAreSwitchedOff() {
        XCTAssertFalse(BuildingScanService.isEnabled, "Shared scans need access rules and reporting before they come back")
    }

    func testNoScanIsFetchedWhileOff() async {
        let record = await BuildingScanService.shared.fetchLatestScan(buildingID: "access-test-building")
        XCTAssertNil(record)
    }

    func testNoScanIsUploadedWhileOff() async throws {
        // A file that doesn't exist: if the upload went past the switch, CloudKit would fail on it and this throws.
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("access-test-\(UUID().uuidString).usdz")
        try await BuildingScanService.shared.upload(usdzURL: missing, buildingID: "access-test-building",
                                                    buildingName: "Access Test", cityName: "Nowhere")
    }
}
