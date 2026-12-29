//
//  BadgeModifiersTests.swift
//  This is the End
//

import XCTest
@testable import AppLib

final class BadgeModifiersTests: XCTestCase {
    func testEmptyBadgesReturnNeutralBaselineModifiers() {
        let mods = BadgeModifiers.from(ownedBadges: [])
        XCTAssertEqual(mods.bulletDamageMultiplier, 1.0, accuracy: 0.001)
        XCTAssertEqual(mods.incomingDamageMultiplier, 1.0, accuracy: 0.001)
        XCTAssertEqual(mods.maxHealth, 100)
        XCTAssertEqual(mods.moveSpeedMultiplier, 1.0, accuracy: 0.001)
        XCTAssertEqual(mods.jumpImpulseMultiplier, 1.0, accuracy: 0.001)
        XCTAssertEqual(mods.stompDamageMultiplier, 1)
        XCTAssertEqual(mods.powerUpDurationMultiplier, 1.0, accuracy: 0.001)
        XCTAssertEqual(mods.bonusCoinsPerPickup, 0)
        XCTAssertEqual(mods.lowHealthDodgeChance, 0.0, accuracy: 0.001)
        XCTAssertFalse(mods.hasDodgeAttack)
        XCTAssertFalse(mods.hasLastStand)
        XCTAssertFalse(mods.hasAutoRegen)
    }

    func testIndividualAndCombinedBadgeModifiersApplyAccurately() {
        let mods = BadgeModifiers.from(ownedBadges: [
            .attack, .health, .run, .jump, .jumpAttack, .plusPUpTime,
            .coin, .closeCall, .dodgeAttack, .lastStand, .restoreHealth, .downEnemyA,
        ])
        XCTAssertEqual(mods.bulletDamageMultiplier, 1.15, accuracy: 0.001)
        XCTAssertEqual(mods.incomingDamageMultiplier, 0.80, accuracy: 0.001)
        XCTAssertEqual(mods.maxHealth, 120)
        XCTAssertEqual(mods.moveSpeedMultiplier, 1.12, accuracy: 0.001)
        XCTAssertEqual(mods.jumpImpulseMultiplier, 1.10, accuracy: 0.001)
        XCTAssertEqual(mods.stompDamageMultiplier, 2)
        XCTAssertEqual(mods.powerUpDurationMultiplier, 1.5, accuracy: 0.001)
        XCTAssertEqual(mods.bonusCoinsPerPickup, 1)
        XCTAssertEqual(mods.lowHealthDodgeChance, 0.25, accuracy: 0.001)
        XCTAssertTrue(mods.hasDodgeAttack)
        XCTAssertTrue(mods.hasLastStand)
        XCTAssertTrue(mods.hasAutoRegen)

        // Dodge attack doubles scaled bullet damage when active
        XCTAssertEqual(mods.scaledBulletDamage(base: 2, dodgeAttackActive: false), 2)
        XCTAssertEqual(mods.scaledBulletDamage(base: 2, dodgeAttackActive: true), 5)
        XCTAssertEqual(mods.scaledIncomingDamage(raw: 25), 20)
    }

    func testGodBadgeAndDefensiveClamping() {
        let godMods = BadgeModifiers.from(ownedBadges: [.god, .dUpADown, .downEnemyA])
        XCTAssertGreaterThanOrEqual(godMods.incomingDamageMultiplier, 0.35)
        XCTAssertEqual(godMods.maxHealth, 120)
        XCTAssertEqual(godMods.bonusCoinsPerPickup, 1)
        XCTAssertGreaterThan(godMods.moveSpeedMultiplier, 1.0)
        XCTAssertGreaterThan(godMods.jumpImpulseMultiplier, 1.0)
    }
}
