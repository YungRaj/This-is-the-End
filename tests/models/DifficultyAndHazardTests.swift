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
}
