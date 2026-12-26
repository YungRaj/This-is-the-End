//
//  ThisIsTheEndUITests.swift
//  This is the End
//

import XCTest

final class ThisIsTheEndUITests: XCTestCase {
    private func saveScreenshot(_ name: String) {
        let dir = "/tmp/tite_swift_playtest"
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: URL(fileURLWithPath: (dir as NSString).appendingPathComponent(name)))
    }

    private func tapNormalized(_ app: XCUIApplication, x: CGFloat, y: CGFloat) {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
    }

    private func pressNormalized(_ app: XCUIApplication, x: CGFloat, y: CGFloat, duration: TimeInterval) {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).press(forDuration: duration)
    }

    func testFullGameFlowAndPlaytest() {
        continueAfterFailure = false

        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10.0))
        Thread.sleep(forTimeInterval: 1.5)
        saveScreenshot("01_main_menu.png")

        // 1. Help menu -> Back
        tapNormalized(app, x: 0.528, y: 0.832)
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("02_help_menu.png")
        tapNormalized(app, x: 0.1125, y: 0.125)
        Thread.sleep(forTimeInterval: 1.0)

        // 2. Settings menu -> Back
        tapNormalized(app, x: 0.773, y: 0.832)
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("03_settings_menu.png")
        tapNormalized(app, x: 0.1125, y: 0.125)
        Thread.sleep(forTimeInterval: 1.0)

        // 3. Play -> Select Game Menu
        tapNormalized(app, x: 0.283, y: 0.814)
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("04_select_game_menu.png")

        // 4. Store overlay -> Back
        tapNormalized(app, x: 0.90, y: 0.125)
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("05_store_menu.png")
        tapNormalized(app, x: 0.216, y: 0.225)
        Thread.sleep(forTimeInterval: 1.2)

        // 5. Create game slot 0 (or keep existing if alert appears)
        tapNormalized(app, x: 0.819, y: 0.294)
        Thread.sleep(forTimeInterval: 0.8)
        let noButton = app.alerts.buttons["No"]
        if noButton.exists {
            noButton.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        saveScreenshot("06_slot_created.png")

        // 6. Play slot 0 -> Loading screen -> Gameplay
        tapNormalized(app, x: 0.653, y: 0.294)
        Thread.sleep(forTimeInterval: 1.5)
        saveScreenshot("07_loading_screen.png")

        Thread.sleep(forTimeInterval: 5.5)
        saveScreenshot("08_gameplay_start.png")

        // 7. Playtest controls: fire at enemy, jump, walk right, walk left
        pressNormalized(app, x: 0.125, y: 0.917, duration: 0.6)
        Thread.sleep(forTimeInterval: 0.4)
        saveScreenshot("09_gameplay_fired.png")

        tapNormalized(app, x: 0.286, y: 0.917)
        Thread.sleep(forTimeInterval: 0.3)
        saveScreenshot("10_gameplay_jumped.png")
        Thread.sleep(forTimeInterval: 1.0)

        pressNormalized(app, x: 0.854, y: 0.917, duration: 0.4)
        saveScreenshot("11_gameplay_walked_right.png")

        pressNormalized(app, x: 0.667, y: 0.917, duration: 0.4)
        saveScreenshot("12_gameplay_walked_left.png")

        // 8. Pause -> Resume -> Pause -> Save and Quit
        tapNormalized(app, x: 0.083, y: 0.091)
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("13_pause_menu.png")

        tapNormalized(app, x: 0.289, y: 0.569)
        Thread.sleep(forTimeInterval: 1.0)

        tapNormalized(app, x: 0.083, y: 0.091)
        Thread.sleep(forTimeInterval: 1.0)
        tapNormalized(app, x: 0.50, y: 0.569)
        Thread.sleep(forTimeInterval: 1.0)
        saveScreenshot("14_back_to_select_menu.png")

        XCTAssertEqual(app.state, .runningForeground)
    }
}
