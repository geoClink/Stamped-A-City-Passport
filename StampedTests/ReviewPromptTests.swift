//
//  ReviewPromptTests.swift
//  StampedTests
//
//  When the app asks for an App Store rating (GlobalProgressManager.shouldAskForReview):
//  only at a happy moment, never in the first session, never soon after an error or the tip jar,
//  at most 3 times a year and 120 days apart.
//

import XCTest
@testable import Stamped_

@MainActor
final class ReviewPromptTests: XCTestCase {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 24 * 60 * 60

    /// A second launch, enough stamps, no past asks, no error and no tip jar: the usual "yes" case
    private func ask(_ reason: GlobalProgressManager.ReviewReason = .stamp, stamps: Int = 3, launches: Int = 2,
                     pastAsks: [Date] = [], lastProblem: Date? = nil, lastTipPrompt: Date? = nil) -> Bool {
        GlobalProgressManager.shouldAskForReview(reason: reason, stampCount: stamps, launchCount: launches,
                                                 pastAsks: pastAsks, lastProblem: lastProblem,
                                                 lastTipPrompt: lastTipPrompt, now: now)
    }

    // The 3rd stamp asks; the 1st and 2nd don't
    func testAsksFromThirdStamp() {
        XCTAssertTrue(ask(.stamp, stamps: 3))
        XCTAssertTrue(ask(.stamp, stamps: 40))
        XCTAssertFalse(ask(.stamp, stamps: 2))
    }

    // Finishing a city, the Bridges list or sharing Then & Now asks, even with few stamps
    func testOtherHappyMomentsAsk() {
        XCTAssertTrue(ask(.finishedCity, stamps: 2))
        XCTAssertTrue(ask(.finishedBridges, stamps: 0))
        XCTAssertTrue(ask(.sharedThenNow, stamps: 0))
    }

    // Never in the first session, whatever happens in it
    func testNeverOnFirstLaunch() {
        XCTAssertFalse(ask(.stamp, stamps: 5, launches: 1))
        XCTAssertFalse(ask(.finishedCity, launches: 1))
        XCTAssertFalse(ask(.sharedThenNow, launches: 1))
    }

    // Not within 10 minutes of an error; fine after that
    func testWaitsAfterAnError() {
        XCTAssertFalse(ask(lastProblem: now.addingTimeInterval(-60)))
        XCTAssertTrue(ask(lastProblem: now.addingTimeInterval(-11 * 60)))
    }

    // Never on top of the tip jar (10/50/150 stamps) or within a day of it
    func testDoesNotCollideWithTipJar() {
        XCTAssertFalse(ask(stamps: 10, lastTipPrompt: now))
        XCTAssertFalse(ask(.finishedCity, lastTipPrompt: now.addingTimeInterval(-3600)))
        XCTAssertTrue(ask(stamps: 11, lastTipPrompt: now.addingTimeInterval(-2 * day)))
    }

    // At most 3 asks in 365 days, at least 120 days apart
    func testRespectsYearlyLimit() {
        XCTAssertFalse(ask(pastAsks: [now.addingTimeInterval(-30 * day)]))
        XCTAssertTrue(ask(pastAsks: [now.addingTimeInterval(-121 * day)]))
        let three = [now.addingTimeInterval(-360 * day), now.addingTimeInterval(-240 * day), now.addingTimeInterval(-121 * day)]
        XCTAssertFalse(ask(pastAsks: three))
        // The oldest is now over a year ago, so there is room again
        let older = [now.addingTimeInterval(-400 * day), now.addingTimeInterval(-240 * day), now.addingTimeInterval(-121 * day)]
        XCTAssertTrue(ask(pastAsks: older))
    }

    // The tip jar milestones still hold, so the two prompts share the 10th stamp only via the tip check
    func testTipJarStillOffersAtTenStamps() {
        XCTAssertTrue(GlobalProgressManager.shouldAskForTip(stampCount: 10, finishedCity: false, timesAsked: 0, hasTipped: false))
    }
}
