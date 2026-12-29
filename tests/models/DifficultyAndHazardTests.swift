//
//  DifficultyAndHazardTests.swift
//  This is the End
//

import Foundation
import XCTest
@testable import AppLib

final class DifficultyAndHazardTests: XCTestCase {
    func testGameDifficultyScalingAndCycling() {
        XCTAssertEqual(GameDifficulty.normal.next(), .veteran)
        XCTAssertEqual(GameDifficulty.veteran.next(), .nightmare)
        XCTAssertEqual(GameDifficulty.nightmare.next(), .normal)

        XCTAssertFalse(GameDifficulty.normal.carriesOverHealth)
        XCTAssertTrue(GameDifficulty.veteran.carriesOverHealth)
        XCTAssertTrue(GameDifficulty.nightmare.carriesOverHealth)

        XCTAssertEqual(GameDifficulty.normal.scaledEnemyHP(4), 4)
        XCTAssertGreaterThan(GameDifficulty.veteran.scaledEnemyHP(4), 4)
        XCTAssertGreaterThan(GameDifficulty.nightmare.scaledEnemyHP(4), GameDifficulty.veteran.scaledEnemyHP(4))

        XCTAssertEqual(GameDifficulty.normal.scaledHazardDamage(20), 20)
        XCTAssertEqual(GameDifficulty.veteran.scaledHazardDamage(20), 25)
        XCTAssertEqual(GameDifficulty.nightmare.scaledHazardDamage(20), 30)
    }

    func testPlayerSettingsPersistsDifficultyViaSecureCoding() throws {
        let settings = PlayerSettings()
        settings.difficulty = .nightmare

        let data = try NSKeyedArchiver.archivedData(withRootObject: settings, requiringSecureCoding: true)
        let decoded = try NSKeyedUnarchiver.unarchivedObject(ofClass: PlayerSettings.self, from: data)
        XCTAssertEqual(decoded?.difficulty, .nightmare)
    }

    func testWorldHazardControllerMapsAllSevenWorlds() {
        XCTAssertEqual(WorldHazardController(world: 1).kind, .none)
        XCTAssertEqual(WorldHazardController(world: 2).kind, .slipperyIce)
        XCTAssertEqual(WorldHazardController(world: 3).kind, .sandstormWind)
        XCTAssertEqual(WorldHazardController(world: 4).kind, .none)
        XCTAssertEqual(WorldHazardController(world: 5).kind, .magmaGeysers)
        XCTAssertEqual(WorldHazardController(world: 6).kind, .laserSweeps)
        XCTAssertEqual(WorldHazardController(world: 7).kind, .meteorShower)

        let ice = WorldHazardController(world: 2)
        XCTAssertNotNil(ice.iceSlideDamping)
        XCTAssertNil(WorldHazardController(world: 1).iceSlideDamping)

        let desert = WorldHazardController(world: 3)
        XCTAssertEqual(desert.horizontalWindPush(isStanding: true), 0)
    }

    func testWorldHazardSpriteTexturesAreBundled() {
        let names = (1...4).map { "magma_geyser_\($0)" }
            + (1...3).map { "lunar_meteor_\($0)" }
            + (1...3).map { "laser_beam_\($0)" }
        for name in names {
            XCTAssertNotNil(UIImage(named: "\(name).png"), "Missing hazard texture \(name).png")
        }
    }

    func testSurvivalPriorityNeverDodgesHazardsOnUnstableGround() {
        let magma = WorldHazardController(world: 5)
        magma.registerActiveHazard(kind: .magmaGeysers, x: 200, y: 0, duration: 2.0)

        // Safe static ground -> wait behind geyser
        XCTAssertEqual(
            magma.recommendedAvoidance(playerPos: CGPoint(x: 100, y: 50), isOnSafeStaticGround: true, tileWidth: 80, playerHeight: 90),
            .wait
        )
        // Unstable support (crumbling bridge / ferry / pit) -> never hesitate!
        XCTAssertEqual(
            magma.recommendedAvoidance(playerPos: CGPoint(x: 100, y: 50), isOnSafeStaticGround: false, tileWidth: 80, playerHeight: 90),
            .none
        )

        let laser = WorldHazardController(world: 6)
        laser.registerActiveHazard(kind: .laserSweeps, x: 100, y: 50, duration: 1.5)
        // Body-height beam on safe ground -> jump over
        XCTAssertEqual(
            laser.recommendedAvoidance(playerPos: CGPoint(x: 100, y: 50), isOnSafeStaticGround: true, tileWidth: 80, playerHeight: 90),
            .jump
        )
        // High overhead beam -> walk safely underneath
        XCTAssertEqual(
            laser.recommendedAvoidance(playerPos: CGPoint(x: 100, y: 0), isOnSafeStaticGround: true, tileWidth: 80, playerHeight: 90),
            .none
        )

        // Fair spawn rule detects crumbling bridges & moving ferries as unstable
        let level = GameLevel.load(world: 5, level: 1)
        if let bridge = level.fallingBridges.first {
            XCTAssertTrue(WorldHazardController.isUnstableColumn(bridge.col, in: level))
        }
        XCTAssertFalse(WorldHazardController.isUnstableColumn(1, in: level))
    }
}
