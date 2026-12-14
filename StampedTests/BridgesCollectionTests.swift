//
//  BridgesCollectionTests.swift
//  StampedTests
//
//  Cross the Bridge's home list and badge: every bridge in BridgeCrossings.json
//  is a real landmark, and the badge counts the same bridges the list shows.
//

import XCTest
@testable import Stamped_

@MainActor
final class BridgesCollectionTests: XCTestCase {

    func testEveryCrossingIsListedOnce() {
        let ids = BridgeCrossing.bridgeIDs
        XCTAssertEqual(ids.count, 20)
        // An id the registry lost would quietly drop a bridge from the list and make the badge unearnable
        XCTAssertEqual(Set(CrossableBridge.all.map(\.id)), ids)
        XCTAssertEqual(CrossableBridge.all.count, ids.count)
    }

    func testBridgeLengthsAreSensible() {
        for bridge in CrossableBridge.all {
            XCTAssertGreaterThan(bridge.crossing.length, 50, bridge.id)
            XCTAssertFalse(bridge.lengthText.isEmpty, bridge.id)
        }
    }

    func testBadgeShowsProgressOutOfAllBridges() throws {
        let badge = try XCTUnwrap(Achievement.allAchievements.first { $0.id == "bridge_crosser" })
        let progress = try XCTUnwrap(badge.progress(manager: GlobalProgressManager.shared))
        XCTAssertEqual(progress.total, BridgeCrossing.bridgeIDs.count)
        XCTAssertEqual(badge.localizedDescription, "Drive across all 20 bridges with Cross the Bridge")
    }
}
