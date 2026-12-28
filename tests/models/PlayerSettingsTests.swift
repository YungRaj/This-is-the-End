//
//  PlayerSettingsTests.swift
//  This is the End
//

import XCTest
@testable import AppLib

final class PlayerSettingsTests: XCTestCase {
    func testPlayerSettingsSecureCodingAndMuteSync() throws {
        let settings = PlayerSettings()
        settings.soundEnabled = false
        settings.hapticsEnabled = false

        let archived = try NSKeyedArchiver.archivedData(withRootObject: settings, requiringSecureCoding: true)
        let decoded = try NSKeyedUnarchiver.unarchivedObject(ofClass: PlayerSettings.self, from: archived)
        XCTAssertNotNil(decoded)
        XCTAssertEqual(decoded?.soundEnabled, false)
        XCTAssertEqual(decoded?.hapticsEnabled, false)

        PlayerSettings.shared.soundEnabled = true
        XCTAssertFalse(SoundEngine.shared.isMuted)
    }
}
