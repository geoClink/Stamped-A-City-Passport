import XCTest
@testable import Stamped_

final class TourAndTipPromptTests: XCTestCase {
    private func makeDefaults() -> UserDefaults {
        let name = "TourAndTipPromptTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    func testTourOfferIsOncePerCity() {
        let defaults = makeDefaults()
        XCTAssertTrue(TourOffer.claim(city: "Rome", defaults: defaults))
        XCTAssertFalse(TourOffer.claim(city: "Rome", defaults: defaults))
        XCTAssertTrue(TourOffer.claim(city: "Paris", defaults: defaults))
    }

    func testEveryCampusHasAnOfficialVisitPage() {
        XCTAssertEqual(CityLocation.City.campusCases.count, 122)
        for campus in CityLocation.City.campusCases {
            XCTAssertEqual(campus.officialVisitURL?.scheme, "https", campus.rawValue)
        }
    }

    func testCitiesHaveNoOfficialVisitPage() {
        XCTAssertNil(CityLocation.City.cityCases.first?.officialVisitURL)
    }

    func testTopProgramsAreTheLargestThreeOverFivePercent() {
        let json = #"""
        {"results":[{"id":1,"latest.academics.program_percentage.history":0.04,
        "latest.academics.program_percentage.engineering":0.3,
        "latest.academics.program_percentage.business_marketing":0.2,
        "latest.academics.program_percentage.biological":0.1,
        "latest.academics.program_percentage.psychology":0.06}]}
        """#
        let programs = CollegeScorecardService.topPrograms(in: Data(json.utf8), unitID: 1)
        XCTAssertEqual(programs.map(\.key), ["engineering", "business_marketing", "biological"])
    }

    private func ask(_ stamps: Int, asked: Int = 0, finished: Bool = false, tipped: Bool = false) -> Bool {
        GlobalProgressManager.shouldAskForTip(stampCount: stamps, finishedCity: finished, timesAsked: asked, hasTipped: tipped)
    }

    func testTipAsksAtTenFiftyAndOneFiftyStamps() {
        XCTAssertFalse(ask(9))
        XCTAssertTrue(ask(10))
        XCTAssertFalse(ask(49, asked: 1))
        XCTAssertTrue(ask(50, asked: 1))
        XCTAssertFalse(ask(149, asked: 2))
        XCTAssertTrue(ask(150, asked: 2))
        XCTAssertFalse(ask(500, asked: 3))
    }

    func testTipIsNeverOnACityCelebrationOrAfterATip() {
        XCTAssertFalse(ask(12, finished: true))
        XCTAssertFalse(ask(60, asked: 1, tipped: true))
    }
}
