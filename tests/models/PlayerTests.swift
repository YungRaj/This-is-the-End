//
//  PlayerTests.swift
//  This is the End
//

import SpriteKit
import UIKit
import XCTest
@testable import AppLib

final class PlayerTests: XCTestCase {
    func testPlayerSecureCodingInitializesBullets() throws {
        let player = Player()
        player.highScore = 9999

        let archived = try NSKeyedArchiver.archivedData(withRootObject: player, requiringSecureCoding: true)
        let allowed: [AnyClass] = [Player.self, NSArray.self, NSMutableArray.self, Achievement.self]
        let decoded = try NSKeyedUnarchiver.unarchivedObject(ofClasses: allowed, from: archived) as? Player

        XCTAssertNotNil(decoded)
        XCTAssertEqual(decoded?.highScore, 9999)
        XCTAssertEqual(decoded?.bullets.count, 0)
    }

    func testPlayerShieldAbsorbsDamageBeforeHealth() {
        let data = GameData()
        data.reset()
        let player = Player()
        player.size = CGSize(width: 60, height: 60)
        player.state = data
        player.activateShield(hits: 2)

        player.takeDamage(30, fromX: 100)
        XCTAssertEqual(data.health, 100)
        XCTAssertEqual(player.shieldHits, 1)
    }

    func testPlayerTakeDamageAndInvulnerabilityFrames() {
        let data = GameData()
        data.reset()
        let player = Player()
        player.state = data

        player.takeDamage(25, fromX: 100)
        XCTAssertEqual(data.health, 75)
        XCTAssertTrue(player.isInvulnerable)

        // Second hit during invulnerability window should be ignored.
        player.takeDamage(25, fromX: 100)
        XCTAssertEqual(data.health, 75)
    }

    func testStormSixUnifiedSpriteFramesAreBundled() {
        let frames = (1...2).map { "stormSix_standing_\($0)" }
            + (1...8).map { "stormSix_walkP_\($0)" }
            + (1...8).map { "stormSix_walkP_shoot_\($0)" }
            + (1...7).map { "stormSix_walkR_\($0)" }
            + (1...6).map { "stormSix_jumpingP_\($0)" }
            + (1...5).map { "stormSix_death_\($0)" }

        var expectedSize: CGSize?
        for frame in frames {
            guard let img = UIImage(named: "\(frame).png") else {
                XCTFail("Missing Storm Six sprite frame \(frame).png")
                continue
            }
            if let expectedSize {
                XCTAssertEqual(img.size, expectedSize, "Frame \(frame).png has mismatched canvas size \(img.size) vs \(expectedSize)")
            } else {
                expectedSize = img.size
            }
        }
    }
}
