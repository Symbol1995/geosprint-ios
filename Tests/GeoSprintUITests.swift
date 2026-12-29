import XCTest
final class GeoSprintUITests: XCTestCase {
    func testDailyFlowAndCapture() throws {
        let app = XCUIApplication();app.launchArguments = ["-screenshotMode", "-language", "en"];app.launch()
        XCTAssertTrue(app.buttons["dailyButton"].waitForExistence(timeout:10));capture("01-home",app)
        app.buttons["dailyButton"].tap()
        XCTAssertTrue(app.buttons["nextClue"].waitForExistence(timeout:5));capture("02-clue",app)
        for _ in 0..<5 { let b=app.buttons["nextClue"];if !b.isHittable { app.swipeUp() }; b.tap() }
        XCTAssertTrue(app.buttons["shareScore"].waitForExistence(timeout:5));capture("03-result",app)
        app.buttons["backButton"].tap();app.buttons["tab-stats"].tap();capture("04-progress",app)
    }
    func testEEAConsentRefusalAndCoreGameplay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-testEEAConsent", "-language", "en"]
        app.launch()
        XCTAssertTrue(app.buttons["adultAds"].waitForExistence(timeout: 10))
        app.buttons["adultAds"].tap()
        // The real published Google consent message, not a local fake dialog.
        let refusal = app.descendants(matching: .any).matching(
            NSPredicate(format: "label IN %@", ["Do not consent", "Reject all", "Reject All", "Decline", "Refuse"])
        ).firstMatch
        guard refusal.waitForExistence(timeout: 60) else {
            capture("consent-form-missing",app)
            XCTFail("Published UMP refusal button was not presented")
            return
        }
        capture("consent-form",app)
        refusal.tap()
        XCTAssertTrue(app.buttons["dailyButton"].waitForExistence(timeout: 30))
        app.buttons["tab-settings"].tap()
        let mode = app.staticTexts["testAdMode"]
        XCTAssertTrue(mode.waitForExistence(timeout: 10))
        let allowedMode = NSPredicate(format: "label IN %@", ["Test ad mode: limited", "Test ad mode: off"])
        expectation(for: allowedMode, evaluatedWith: mode)
        waitForExpectations(timeout: 30)
        XCTAssertEqual(app.staticTexts["testCookieSetting"].label,"Limited cookie setting: 0")
        XCTAssertTrue(app.buttons["privacyOptions"].exists, "Privacy choices remain accessible after denial")
        XCTAssertEqual(app.staticTexts["testBannerUnit"].label, "Test banner: ca-app-pub-3940256099942544/2435281174")
        capture("consent-refused-mode",app)
        if mode.label == "Test ad mode: limited" {
            app.buttons["tab-stats"].tap()
            // Enter the real banner screen; SDK may decline inventory after consent refusal.
            // This validates the test-only ad path without creating live ad impressions.
            capture("limited-test-ad-screen",app)
        }
        app.buttons["tab-home"].tap()
        XCTAssertTrue(app.buttons["dailyButton"].waitForExistence(timeout: 10))
        app.buttons["dailyButton"].tap()
        XCTAssertTrue(app.buttons["nextClue"].waitForExistence(timeout: 10))
        capture("consent-refused-gameplay",app)
    }
    private func capture(_ name:String,_ app:XCUIApplication){let a=XCTAttachment(screenshot:app.screenshot());a.name=name;a.lifetime = .keepAlways;add(a)}
}
