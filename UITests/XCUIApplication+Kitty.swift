import XCTest

extension XCUIApplication {

    /// A freshly created app with the base arguments every UI test needs: a pinned
    /// locale, its own Keychain item for trusted contacts (so a developer's real list
    /// is never touched), and whatever else this test needs. Not yet launched, so a
    /// caller that must touch the app first — resetting a system authorization, for
    /// instance — still can before calling `launch()`.
    @MainActor
    static func forTesting(_ switches: [String] = [], locale: String = "en_GB") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLocale", locale, "-AppleLanguages", "(en)", "-kitty.uiTest"] + switches
        return app
    }

    /// A tab's button. Looked for in the tab bar first. On a wide screen the tabs
    /// sit in a toolbar and there is no tab bar at all, so if that finds nothing
    /// the button is looked for by its label anywhere in the app. If neither finds
    /// it, the failure carries the whole hierarchy, so the log says what was there.
    @MainActor
    func tab(_ name: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let inBar = tabBars.buttons[name]
        if inBar.waitForExistence(timeout: 3) { return inBar }
        let byLabel = descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
        if byLabel.waitForExistence(timeout: 3) { return byLabel }
        XCTFail("No tab named \(name). The app shows:\n\(debugDescription)", file: file, line: line)
        return inBar
    }

    /// The first button in a navigation bar, which is its leading one. If the typed
    /// query finds nothing, the bar's first hittable child that is not its title is
    /// used, and a miss prints the hierarchy so the log says what the bar held.
    @MainActor
    func firstButton(inBar title: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let bar = navigationBars[title]
        let typed = bar.buttons.firstMatch
        if typed.waitForExistence(timeout: 3) { return typed }
        let children = bar.descendants(matching: .any).allElementsBoundByIndex
        if let child = children.first(where: { $0.isHittable && $0.elementType != .staticText }) { return child }
        XCTFail("No button in the \(title) bar. The app shows:\n\(debugDescription)", file: file, line: line)
        return typed
    }

    /// Scrolls until the element exists and can actually be tapped. Scrolls down the
    /// page by default; `towardsTop` scrolls back up, for something above the
    /// current scroll position. If the element is not found that way, the other
    /// direction is tried before giving up, so a test does not depend on knowing
    /// how tall the rows above it happen to be.
    @MainActor
    func reveal(
        _ element: XCUIElement, towardsTop: Bool = false,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        for upwards in [towardsTop, !towardsTop] {
            var attempts = 0
            while !isRevealed(element) && attempts < 30 {
                if upwards {
                    swipeDown(velocity: .slow)
                } else {
                    swipeUp(velocity: .slow)
                }
                attempts += 1
            }
            if isRevealed(element) { break }
        }
        XCTAssertTrue(isRevealed(element), "Could not reach \(element)", file: file, line: line)
    }

    /// Whether the element is hittable and wholly clear of the tab bar, which floats
    /// over the scrolling content. `isHittable` alone is true while only a sliver shows
    /// above the tab bar, and a tap then lands on that sliver: for the nation menu that
    /// is the row's inset, outside the control, so the menu never opens.
    @MainActor
    private func isRevealed(_ element: XCUIElement) -> Bool {
        guard element.exists && element.isHittable else { return false }
        let tabBar = tabBars.firstMatch
        return !tabBar.exists || element.frame.maxY <= tabBar.frame.minY
    }

    /// The first element of any type whose label contains `fragment`, for text a test
    /// knows only part of, or whose element type it should not depend on.
    @MainActor
    func element(containing fragment: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", fragment)).firstMatch
    }

    /// Opens Refuges from the Nearby tab.
    @MainActor
    func openRefuges(file: StaticString = #filePath, line: UInt = #line) {
        tab("Nearby").tap()
        let link = buttons["nearby.refuges"]
        reveal(link, file: file, line: line)
        link.tap()
    }

    /// Opens the iPhone features from the link at the foot of Get help.
    @MainActor
    func openIPhoneFeatures(file: StaticString = #filePath, line: UInt = #line) {
        tab("Get help").tap()
        let link = buttons["help.features.link"]
        reveal(link, file: file, line: line)
        link.tap()
    }

    /// Closes a confirmation WITHOUT confirming it. Prefers an explicit Cancel (the
    /// action-sheet presentation); otherwise uses the popover's own dismiss region,
    /// which is what tapping outside a popover hits. Tapping the navigation bar does
    /// not dismiss it.
    @MainActor
    func dismissConfirmation() {
        let cancel = buttons["Cancel"]
        let dismissRegion = otherElements["PopoverDismissRegion"]
        if cancel.exists && cancel.isHittable {
            cancel.tap()
        } else if dismissRegion.exists {
            dismissRegion.tap()
        } else {
            coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.05)).tap()
        }
        // The dialog's backdrop outlives the dialog by a moment and takes any tap
        // made in that time. Waiting here means no caller can tap into it.
        _ = dismissRegion.waitForNonExistence(timeout: 3)
    }

    /// Switches Test Mode on in Settings, then returns to the Alert tab.
    @MainActor
    func turnOnTestMode(file: StaticString = #filePath, line: UInt = #line) {
        tab("Settings").tap()
        let toggle = switches["settings.testMode"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3), file: file, line: line)
        // Tap the switch itself: tapping a Form row's label does not flip a Toggle
        // on iOS 17 and later.
        let knob = toggle.switches.firstMatch
        (knob.exists ? knob : toggle).tap()
        if toggle.value as? String != "1" {
            // On iOS 26/27's Liquid Glass switch, a very short synthetic tap can be
            // swallowed without flipping the control. Fall back to a coordinate
            // press-and-drag across the switch, which reliably reproduces a real
            // finger dragging the knob across.
            let target = knob.exists ? knob : toggle
            target.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: target.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        }
        XCTAssertEqual(toggle.value as? String, "1", "Test Mode did not switch on", file: file, line: line)
        tab("Alert").tap()
    }
}
