import XCTest
@testable import GeoSprint

final class QuizTests: XCTestCase {
    func testAdPrivacyPolicyFailsClosedAndRespectsTracking() {
        for adult in [false, true] {
            for consent in [false, true] {
                for regionalNotRequired in [false, true] {
                    for authorized in [false, true] {
                        let mode = AdPrivacyPolicy.mode(adultAdsEnabled: adult, consentReady: consent,
                                                        regionalConsentNotRequired: regionalNotRequired,
                                                        trackingAuthorized: authorized)
                        XCTAssertEqual(mode, !adult || !consent ? .off : regionalNotRequired && authorized ? .nonPersonalized : .limited)
                        XCTAssertEqual(AdPrivacyPolicy.mayRequestTracking(adultAdsEnabled: adult, consentReady: consent,
                                                                           regionalConsentNotRequired: regionalNotRequired),
                                       adult && consent && regionalNotRequired)
                    }
                }
            }
        }
    }
    func testBundleAndDeterminism() throws {
        let pack = try QuizPack.bundled()
        XCTAssertGreaterThanOrEqual(pack.countries.count, 130)
        let days = 21000..<(21000+pack.countries.count * 2)
        for day in days {
            let round = try XCTUnwrap(pack.daily(day: day))
            XCTAssertEqual(round, pack.daily(day: day))
            XCTAssertEqual(Set(round.options).count, 4)
            XCTAssertTrue(round.options.contains(round.answer))
        }
        let first = 21000 - 21000 % pack.countries.count
        XCTAssertEqual(Set((first..<first+pack.countries.count).compactMap { pack.daily(day:$0)?.answer.code }).count,pack.countries.count)
    }
    func testWrongAndSkippedAndScore() throws {
        let pack = try QuizPack.bundled()
        var r = try XCTUnwrap(pack.daily(day: 20000))
        let wrong = try XCTUnwrap(r.options.first { $0 != r.answer })
        r.guess(wrong.code); r.guess(wrong.code)
        XCTAssertEqual(r.clue, 1)
        r.skip(); XCTAssertEqual(r.clue, 2)
        r.guess(r.answer.code); XCTAssertTrue(r.finished); XCTAssertEqual(r.points,3)
        r.skip(); XCTAssertEqual(r.points,3)
        XCTAssertFalse(r.shareGrid.contains(r.answer.flag)); XCTAssertFalse(r.shareGrid.contains(r.answer.name))
    }
    func testLossAndIdempotence() throws {
        let pack = try QuizPack.bundled()
        var r = try XCTUnwrap(pack.daily(day: 20001)); for _ in 0..<5 { r.skip() }
        XCTAssertTrue(r.finished);XCTAssertEqual(r.points,0)
        var p = Progress();p.complete(r);p.complete(r)
        XCTAssertEqual(p.results.count,1);XCTAssertEqual(p.streak(today:20001),1);XCTAssertEqual(p.streak(today:20002),1);XCTAssertEqual(p.streak(today:20003),0)
    }
    func testBonusUniqueOptions() throws {
        let pack = try QuizPack.bundled();let r=try XCTUnwrap(pack.practice(seed:22,bonus:true));XCTAssertEqual(Set(r.options).count,6);XCTAssertTrue(r.options.contains(r.answer))
    }
    func testRoundPersistence() throws {
        let pack=try QuizPack.bundled();var r=try XCTUnwrap(pack.daily(day:20977));r.skip()
        var p=Progress();p.dailyInProgress=r
        let decoded=try JSONDecoder().decode(Progress.self,from:JSONEncoder().encode(p))
        XCTAssertEqual(decoded.dailyInProgress,r)
    }
}
