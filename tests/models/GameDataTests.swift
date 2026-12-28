//
//  GameDataTests.swift
//  This is the End
//

import XCTest
@testable import AppLib

final class GameDataTests: XCTestCase {
    func testGameDataSaveAndLoadPreservesState() {
        let testSlot: Int32 = 4
        guard let data = GameData.loadInstance(withState: testSlot) else {
            XCTFail("Expected valid GameData for slot \(testSlot)")
            return
        }
        data.removeFilePath(atState: testSlot)

        data.worlds = 3
        data.levels = 2
        data.lives = 7
        data.health = 85
        data.score = 12345
        data.coins = 42
        data.kills = 19
        data.shotsFired = 100

        data.addBadge(Badge(type: .god))
        data.addPowerUp(PowerUp(type: .attack))
        data.save(toState: testSlot)

        guard let reloaded = GameData.loadInstance(withState: testSlot) else {
            XCTFail("Expected reloaded GameData")
            return
        }
        XCTAssertTrue(reloaded.filePathExists)
        XCTAssertEqual(reloaded.worlds, 3)
        XCTAssertEqual(reloaded.levels, 2)
        XCTAssertEqual(reloaded.lives, 7)
        XCTAssertEqual(reloaded.health, 85)
        XCTAssertEqual(reloaded.score, 12345)
        XCTAssertEqual(reloaded.coins, 42)
        XCTAssertEqual(reloaded.kills, 19)
        XCTAssertEqual(reloaded.shotsFired, 100)
        XCTAssertEqual(reloaded.numBadges(), 1)
        XCTAssertEqual(reloaded.numBadges(ofType: .god), 1)
        XCTAssertEqual(reloaded.numPowerUps(), 1)
        XCTAssertEqual(reloaded.numPowerUps(ofType: .attack), 1)

        reloaded.removeFilePath(atState: testSlot)
    }

    func testGameDataInvalidStateReturnsNil() {
        XCTAssertNil(GameData.loadInstance(withState: -1))
        XCTAssertNil(GameData.loadInstance(withState: 5))
    }

    func testGameDataResetAndInventoryCounters() {
        let data = GameData()
        data.worlds = 5
        data.levels = 3
        data.lives = 1
        data.health = 20
        data.score = 999
        data.coins = 77
        data.addBadge(Badge(type: .attack))
        data.addBadge(Badge(type: .attack))
        data.addBadge(Badge(type: .god))
        data.addPowerUp(PowerUp(type: .health))
        data.addPowerUp(PowerUp(type: .jump))

        XCTAssertEqual(data.numBadges(), 3)
        XCTAssertEqual(data.numBadges(ofType: .attack), 2)
        XCTAssertEqual(data.numBadges(ofType: .god), 1)
        XCTAssertEqual(data.numPowerUps(), 2)
        XCTAssertEqual(data.numPowerUps(ofType: .health), 1)
        XCTAssertEqual(data.numPowerUps(ofType: .jump), 1)

        data.reset()
        XCTAssertEqual(data.worlds, 1)
        XCTAssertEqual(data.levels, 1)
        XCTAssertEqual(data.lives, 5)
        XCTAssertEqual(data.health, 100)
        XCTAssertEqual(data.score, 0)
        XCTAssertEqual(data.coins, 0)
    }
}
