//
//  ThisIsTheEndUITests.swift
//  This is the End
//

import AccessibilityID
import XCTest

final class ThisIsTheEndUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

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

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10.0))
        return app
    }

    func testMainMenuAndHelpFieldManualTabs() {
        let app = launchApp()

        let playButton = app.buttons[AccessibilityID.MainMenu.playButton]
        let helpButton = app.buttons[AccessibilityID.MainMenu.helpButton]
        let settingsButton = app.buttons[AccessibilityID.MainMenu.settingsButton]

        XCTAssertTrue(playButton.waitForExistence(timeout: 5.0))
        XCTAssertTrue(helpButton.exists)
        XCTAssertTrue(settingsButton.exists)
        saveScreenshot("01_main_menu.png")

        // Open Help Field Manual
        helpButton.tap()
        let tab0 = app.buttons[AccessibilityID.HelpMenu.tab(0)]
        let tab1 = app.buttons[AccessibilityID.HelpMenu.tab(1)]
        let tab2 = app.buttons[AccessibilityID.HelpMenu.tab(2)]
        let backButton = app.buttons[AccessibilityID.HelpMenu.backButton]

        XCTAssertTrue(tab0.waitForExistence(timeout: 5.0))
        XCTAssertTrue(tab0.isSelected)
        XCTAssertTrue(tab1.exists)
        XCTAssertTrue(tab2.exists)
        saveScreenshot("02_help_controls.png")

        // Switch to POWER-UPS tab
        tab1.tap()
        XCTAssertTrue(tab1.isSelected)
        XCTAssertFalse(tab0.isSelected)
        saveScreenshot("02_help_powerups.png")

        // Switch to HAZARDS & BOSS tab
        tab2.tap()
        XCTAssertTrue(tab2.isSelected)
        XCTAssertFalse(tab1.isSelected)
        saveScreenshot("02_help_hazards.png")

        // Return to Main Menu
        backButton.tap()
        XCTAssertTrue(playButton.waitForExistence(timeout: 5.0))
    }

    func testSettingsMenuTogglesAndBack() {
        let app = launchApp()

        let settingsButton = app.buttons[AccessibilityID.MainMenu.settingsButton]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5.0))
        settingsButton.tap()

        let soundToggle = app.buttons[AccessibilityID.SettingsMenu.soundToggle]
        let hapticsToggle = app.buttons[AccessibilityID.SettingsMenu.hapticsToggle]
        let difficultyToggle = app.buttons[AccessibilityID.SettingsMenu.difficultyToggle]
        let gameCenterButton = app.buttons[AccessibilityID.SettingsMenu.gameCenterButton]
        let backButton = app.buttons[AccessibilityID.SettingsMenu.backButton]

        XCTAssertTrue(soundToggle.waitForExistence(timeout: 5.0))
        XCTAssertTrue(hapticsToggle.exists)
        XCTAssertTrue(difficultyToggle.exists)
        XCTAssertTrue(gameCenterButton.exists)

        let initialSound = soundToggle.value as? String
        soundToggle.tap()
        XCTAssertNotEqual(soundToggle.value as? String, initialSound)
        // Restore original Sound FX state
        soundToggle.tap()
        XCTAssertEqual(soundToggle.value as? String, initialSound)

        let initialHaptics = hapticsToggle.value as? String
        hapticsToggle.tap()
        XCTAssertNotEqual(hapticsToggle.value as? String, initialHaptics)
        // Restore original Haptics state
        hapticsToggle.tap()
        XCTAssertEqual(hapticsToggle.value as? String, initialHaptics)

        // Cycle difficulty through all 3 modes and return to initial value
        let initialDifficulty = difficultyToggle.value as? String
        difficultyToggle.tap()
        XCTAssertNotEqual(difficultyToggle.value as? String, initialDifficulty)
        difficultyToggle.tap()
        difficultyToggle.tap()
        XCTAssertEqual(difficultyToggle.value as? String, initialDifficulty)
        saveScreenshot("03_settings_menu.png")

        backButton.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.MainMenu.playButton].waitForExistence(timeout: 5.0))
    }

    func testSelectGameAndStoreOverlay() {
        let app = launchApp()

        let playButton = app.buttons[AccessibilityID.MainMenu.playButton]
        XCTAssertTrue(playButton.waitForExistence(timeout: 5.0))
        playButton.tap()

        let storeButton = app.buttons[AccessibilityID.SelectGame.storeButton]
        let selectBackButton = app.buttons[AccessibilityID.SelectGame.backButton]
        XCTAssertTrue(storeButton.waitForExistence(timeout: 5.0))
        XCTAssertTrue(selectBackButton.exists)
        saveScreenshot("04_select_game_menu.png")

        // Open Store overlay and verify 3 retro tabs + catalog scroll view
        storeButton.tap()
        let storeScroll = app.scrollViews[AccessibilityID.Store.scrollView]
        let storeBackButton = app.buttons[AccessibilityID.Store.backButton]
        let restoreButton = app.buttons[AccessibilityID.Store.restoreButton]
        let storeTab0 = app.buttons[AccessibilityID.Store.tab(0)]
        let storeTab1 = app.buttons[AccessibilityID.Store.tab(1)]
        let storeTab2 = app.buttons[AccessibilityID.Store.tab(2)]

        XCTAssertTrue(storeScroll.waitForExistence(timeout: 5.0))
        XCTAssertTrue(storeBackButton.exists)
        XCTAssertTrue(restoreButton.exists)
        XCTAssertTrue(storeTab0.isSelected)
        let watchAdButton = app.buttons[AccessibilityID.Store.watchAdCoinsButton]
        XCTAssertTrue(watchAdButton.exists)
        saveScreenshot("05_store_coins.png")

        storeTab1.tap()
        XCTAssertTrue(storeTab1.isSelected)
        XCTAssertFalse(storeTab0.isSelected)
        saveScreenshot("05_store_powerups.png")

        storeTab2.tap()
        XCTAssertTrue(storeTab2.isSelected)
        XCTAssertFalse(storeTab1.isSelected)
        storeScroll.swipeUp()
        saveScreenshot("05_store_badges.png")

        // Close Store overlay and return to Main Menu
        storeBackButton.tap()
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertTrue(selectBackButton.waitForExistence(timeout: 5.0))
        selectBackButton.tap()
        XCTAssertTrue(playButton.waitForExistence(timeout: 5.0))
    }

    func testGameplayControlsAndPauseFlow() {
        let app = launchApp()

        let playButton = app.buttons[AccessibilityID.MainMenu.playButton]
        XCTAssertTrue(playButton.waitForExistence(timeout: 5.0))
        playButton.tap()

        let selectBackButton = app.buttons[AccessibilityID.SelectGame.backButton]
        XCTAssertTrue(selectBackButton.waitForExistence(timeout: 5.0))

        // Ensure slot 0 exists (dismiss overwrite confirmation if slot already populated)
        tapNormalized(app, x: 0.819, y: 0.294)
        Thread.sleep(forTimeInterval: 0.8)
        let noButton = app.alerts.buttons["No"]
        if noButton.exists {
            noButton.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }

        // Launch slot 0 -> Loading screen -> Gameplay
        tapNormalized(app, x: 0.653, y: 0.294)
        Thread.sleep(forTimeInterval: 1.5)
        saveScreenshot("07_loading_screen.png")

        Thread.sleep(forTimeInterval: 5.5)
        saveScreenshot("08_gameplay_start.png")

        // Exercise HUD controls: fire, jump, walk right, walk left
        pressNormalized(app, x: 0.125, y: 0.917, duration: 0.6)
        Thread.sleep(forTimeInterval: 0.3)
        tapNormalized(app, x: 0.286, y: 0.917)
        Thread.sleep(forTimeInterval: 0.8)
        pressNormalized(app, x: 0.854, y: 0.917, duration: 0.4)
        pressNormalized(app, x: 0.667, y: 0.917, duration: 0.4)
        saveScreenshot("09_gameplay_controls.png")

        // Pause -> Open Store -> Close Store -> Resume -> Pause -> Save and Quit
        tapNormalized(app, x: 0.083, y: 0.091)
        let pauseStoreButton = app.buttons[AccessibilityID.InterruptMenu.storeButton]
        XCTAssertTrue(pauseStoreButton.waitForExistence(timeout: 5.0))
        saveScreenshot("10_pause_menu.png")

        // Open Store directly from Pause menu, verify it loads, then close back to Pause
        pauseStoreButton.tap()
        let pauseStoreScroll = app.scrollViews[AccessibilityID.Store.scrollView]
        let pauseStoreBack = app.buttons[AccessibilityID.Store.backButton]
        XCTAssertTrue(pauseStoreScroll.waitForExistence(timeout: 5.0))
        pauseStoreBack.tap()
        XCTAssertTrue(pauseStoreButton.waitForExistence(timeout: 5.0))

        // Resume
        tapNormalized(app, x: 0.289, y: 0.569)
        Thread.sleep(forTimeInterval: 0.8)

        // Pause again and Save & Quit back to Select Game menu
        tapNormalized(app, x: 0.083, y: 0.091)
        Thread.sleep(forTimeInterval: 0.8)
        tapNormalized(app, x: 0.50, y: 0.569)
        XCTAssertTrue(selectBackButton.waitForExistence(timeout: 5.0))
        XCTAssertEqual(app.state, .runningForeground)
    }
}
