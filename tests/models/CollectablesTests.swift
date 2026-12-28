//
//  CollectablesTests.swift
//  This is the End
//

import SpriteKit
import UIKit
import XCTest
@testable import AppLib

final class CollectablesTests: XCTestCase {
    func testBadgeTypesSecureCodingAndAssets() throws {
        for type in BadgeType.allCases {
            XCTAssertNotNil(
                UIImage(named: "\(type.assetName).png"),
                "Missing badge texture \(type.assetName).png"
            )
        }

        let badge = Badge(type: .lastStand)
        let archived = try NSKeyedArchiver.archivedData(withRootObject: badge, requiringSecureCoding: true)
        let decoded = try NSKeyedUnarchiver.unarchivedObject(ofClass: Badge.self, from: archived)
        XCTAssertEqual(decoded?.type, .lastStand)

        badge.activate()
        XCTAssertNotNil(badge.action(forKey: Badge.actionDisappearKey))
    }

    func testPowerUpTypesSecureCodingAndAssets() throws {
        for type in PowerUpType.allCases {
            for frame in 1...4 {
                XCTAssertNotNil(
                    UIImage(named: "\(type.assetName)\(frame).png"),
                    "Missing power-up frame \(type.assetName)\(frame).png"
                )
            }
        }

        let powerUp = PowerUp(type: .defense)
        XCTAssertNotNil(powerUp.action(forKey: PowerUp.actionAnimationKey))

        let archived = try NSKeyedArchiver.archivedData(withRootObject: powerUp, requiringSecureCoding: true)
        let decoded = try NSKeyedUnarchiver.unarchivedObject(ofClass: PowerUp.self, from: archived)
        XCTAssertEqual(decoded?.type, .defense)

        SoundEngine.shared.isMuted = true
        powerUp.activate()
        XCTAssertNil(powerUp.action(forKey: PowerUp.actionAnimationKey))
        XCTAssertNotNil(powerUp.action(forKey: PowerUp.actionDisappearKey))
        SoundEngine.shared.isMuted = false
    }

    func testCoinAnimationAssetsAndActivate() {
        for frame in 1...4 {
            XCTAssertNotNil(UIImage(named: "Coin\(frame).png"), "Missing Coin\(frame).png")
        }

        let coin = Coin()
        XCTAssertNotNil(coin.action(forKey: Coin.actionAnimationKey))

        SoundEngine.shared.isMuted = true
        coin.activate()
        XCTAssertNil(coin.action(forKey: Coin.actionAnimationKey))
        XCTAssertNotNil(coin.action(forKey: Coin.actionDisappearKey))
        SoundEngine.shared.isMuted = false
    }
}
