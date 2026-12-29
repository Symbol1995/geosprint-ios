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
    private func capture(_ name:String,_ app:XCUIApplication){let a=XCTAttachment(screenshot:app.screenshot());a.name=name;a.lifetime = .keepAlways;add(a)}
}
