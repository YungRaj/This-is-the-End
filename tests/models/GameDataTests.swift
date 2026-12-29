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

    func testReplayLevelSnapshotRollsBackStatsInventoryAndWalletCoins() {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("ReplayWalletTest-\(UUID().uuidString).json")
        let wallet = StoreWallet(storageURL: url)
        defer { try? FileManager.default.removeItem(at: url) }

        wallet.addCoins(50)
        let data = GameData()
        data.worlds = 2
        data.levels = 1
        data.lives = 4
        data.health = 90
        data.score = 1200
        data.coins = 15
        data.kills = 8
        data.shotsFired = 40
        data.addBadge(Badge(type: .attack))
        data.addPowerUp(PowerUp(type: .health))

        // Capture pre-level baseline
        data.captureLevelStartSnapshot(wallet: wallet)

        // Simulate playing & beating the level (gaining score, coins, kills, shots, pickups)
        data.score += 500
        data.coins += 20
        data.lives -= 1
        data.health = 55
        data.kills += 12
        data.shotsFired += 75
        data.addBadge(Badge(type: .god))
        data.addPowerUp(PowerUp(type: .defense))
        wallet.addCoins(20)

        // Replay -> everything rolls back cleanly so players cannot farm stats/coins
        XCTAssertTrue(data.restoreLevelStartSnapshot(wallet: wallet))
        XCTAssertEqual(data.worlds, 2)
        XCTAssertEqual(data.levels, 1)
        XCTAssertEqual(data.lives, 4)
        XCTAssertEqual(data.health, 90)
        XCTAssertEqual(data.score, 1200)
        XCTAssertEqual(data.coins, 15)
        XCTAssertEqual(data.kills, 8)
        XCTAssertEqual(data.shotsFired, 40)
        XCTAssertEqual(data.numBadges(), 1)
        XCTAssertEqual(data.numPowerUps(), 1)
        XCTAssertEqual(wallet.coins, 50)
    }
}
