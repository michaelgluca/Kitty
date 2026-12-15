import XCTest

/// Settings > Support Kitty G, against fixed tips (`-kitty.stubTips`), so nothing
/// reaches the App Store and nothing is charged.
//
// Swift 6 strict mode: see HelpCallTests for why the class is nonisolated and the
// methods are @MainActor.
final class SupportTests: XCTestCase {

    @MainActor
    private func openSupport() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication.forTesting(["-kitty.stubTips"])
        app.launch()
        app.tab("Settings").tap()
        let row = app.buttons["settings.support"]
        app.reveal(row)
        row.tap()
        return app
    }

    @MainActor
    func testTipsAreOfferedAndSayThankYou() {
        let app = openSupport()
        let small = app.buttons["support.tip.test.tip.small"]
        XCTAssertTrue(small.waitForExistence(timeout: 5), "The tips were not offered")
        XCTAssertTrue(app.buttons["support.tip.test.tip.large"].exists)
        XCTAssertTrue(small.label.contains("£0.99"), "A tip must be read out with its price")
        app.reveal(small)
        small.tap()
        let result = app.descendants(matching: .any)["support.result"]
        XCTAssertTrue(result.waitForExistence(timeout: 5), "No word after a tip went through")
        XCTAssertTrue(result.label.contains("Thank you"))
    }

    @MainActor
    func testScreenSaysWhatATipLeavesBehind() {
        let app = openSupport()
        let note = app.element(containing: "purchase history")
        app.reveal(note)
        XCTAssertTrue(note.exists, "The screen must say a tip shows in purchase history")
    }

    /// Settings > About > Privacy. App Review asks for the privacy policy inside the
    /// app, so the screen must be there and must say the one thing that does leave
    /// the phone.
    @MainActor
    func testPrivacyStatementIsInTheAppAndSaysWhatGoesToApple() {
        continueAfterFailure = false
        let app = XCUIApplication.forTesting()
        app.launch()
        app.tab("Settings").tap()
        let row = app.buttons["settings.privacy"]
        app.reveal(row)
        row.tap()
        XCTAssertTrue(app.navigationBars["Privacy"].waitForExistence(timeout: 5), "The privacy statement did not open")
        XCTAssertTrue(app.element(containing: "Nothing. Kitty G has no account").exists)
        let location = app.element(containing: "goes to Apple while you use that tab")
        app.reveal(location)
        XCTAssertTrue(location.exists, "The statement must say Nearby sends location to Apple")
    }
}
