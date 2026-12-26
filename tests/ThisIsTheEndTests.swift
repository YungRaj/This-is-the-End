//
//  ThisIsTheEndTests.swift
//  This is the End
//

import SpriteKit
import UIKit
import XCTest
@testable import AppLib

final class ThisIsTheEndTests: XCTestCase {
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

    func testSKNumberNodeHandlesEdgeCasesWithoutCrashing() {
        let node = SKNumberNode(
            number: 0,
            size: CGSize(width: 100, height: 20),
            position: .zero,
            sizeOfDigit: CGSize(width: 20, height: 20),
            numberOfDigits: 4,
            shouldFillEmptyDigitsWithZeros: false
        )
        XCTAssertEqual(node.children.count, 4)

        node.number = 100
        node.number = 9
        node.number = 999_999
        node.number = -42
        node.number = 0

        let zeroPadded = SKNumberNode(
            number: 42,
            size: CGSize(width: 100, height: 20),
            position: .zero,
            sizeOfDigit: CGSize(width: 20, height: 20),
            numberOfDigits: 5,
            shouldFillEmptyDigitsWithZeros: true
        )
        zeroPadded.number = 7
        XCTAssertEqual(zeroPadded.children.count, 5)
    }

    func testCheckCollisionDetectsOverlap() {
        let a = SKSpriteNode(color: .white, size: CGSize(width: 100, height: 100))
        let b = SKSpriteNode(color: .white, size: CGSize(width: 50, height: 50))

        a.position = .zero
        b.position = CGPoint(x: 10, y: 0)
        XCTAssertTrue(checkCollision(a, b))

        b.position = CGPoint(x: 200, y: 0)
        XCTAssertFalse(checkCollision(a, b))
    }

    func testSKButtonResetsOnTouchCancel() {
        let button = SKButton.button(
            texture: nil,
            size: CGSize(width: 50, height: 50),
            childTexture: nil,
            childSize: CGSize(width: 30, height: 30)
        )
        button.isSelected = true
        XCTAssertTrue(button.isSelected)

        button.touchesCancelled([], with: nil)
        XCTAssertFalse(button.isSelected)
    }
}
