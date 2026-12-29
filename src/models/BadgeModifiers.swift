//
//  BadgeModifiers.swift
//  This is the End
//

import CoreGraphics
import Foundation

/// Aggregates passive combat, movement, survival, and economy modifiers from the player's
/// unlocked ``BadgeType`` set in ``StoreWallet``.
struct BadgeModifiers: Equatable {
    let bulletDamageMultiplier: Double
    let incomingDamageMultiplier: Double
    let maxHealth: Int32
    let moveSpeedMultiplier: CGFloat
    let jumpImpulseMultiplier: CGFloat
    let stompDamageMultiplier: Int32
    let powerUpDurationMultiplier: Double
    let bonusCoinsPerPickup: Int32
    let lowHealthDodgeChance: Double
    let hasDodgeAttack: Bool
    let hasLastStand: Bool
    let hasAutoRegen: Bool

    /// Evaluates active modifiers for `ownedBadges` (defaults to ``StoreWallet/shared``).
    static func from(ownedBadges: Set<BadgeType> = StoreWallet.shared.ownedBadges) -> BadgeModifiers {
        var bulletDmg = 1.0
        var incomingDmg = 1.0
        var maxHP: Int32 = 100
        var moveSpeed: CGFloat = 1.0
        var jumpImpulse: CGFloat = 1.0
        var stompMult: Int32 = 1
        var pUpDuration = 1.0
        var bonusCoins: Int32 = 0
        var dodgeChance = 0.0

        if ownedBadges.contains(.attack) { bulletDmg += 0.15 }
        if ownedBadges.contains(.aUpDDown) {
            bulletDmg += 0.35
            incomingDmg += 0.20
        }
        if ownedBadges.contains(.dUpADown) {
            incomingDmg -= 0.25
            bulletDmg -= 0.15
        }
        if ownedBadges.contains(.downEnemyA) { incomingDmg -= 0.20 }
        if ownedBadges.contains(.health) { maxHP += 20 }
        if ownedBadges.contains(.run) { moveSpeed += 0.12 }
        if ownedBadges.contains(.jump) { jumpImpulse += 0.10 }
        if ownedBadges.contains(.jumpAttack) { stompMult = 2 }
        if ownedBadges.contains(.plusPUpTime) { pUpDuration += 0.50 }
        if ownedBadges.contains(.coin) { bonusCoins += 1 }
        if ownedBadges.contains(.closeCall) { dodgeChance = 0.25 }

        if ownedBadges.contains(.god) {
            bulletDmg += 0.25
            incomingDmg -= 0.25
            maxHP += 20
            moveSpeed += 0.10
            jumpImpulse += 0.08
            bonusCoins += 1
        }

        return BadgeModifiers(
            bulletDamageMultiplier: max(0.5, bulletDmg),
            incomingDamageMultiplier: max(0.35, incomingDmg),
            maxHealth: maxHP,
            moveSpeedMultiplier: moveSpeed,
            jumpImpulseMultiplier: jumpImpulse,
            stompDamageMultiplier: stompMult,
            powerUpDurationMultiplier: pUpDuration,
            bonusCoinsPerPickup: bonusCoins,
            lowHealthDodgeChance: dodgeChance,
            hasDodgeAttack: ownedBadges.contains(.dodgeAttack),
            hasLastStand: ownedBadges.contains(.lastStand),
            hasAutoRegen: ownedBadges.contains(.restoreHealth)
        )
    }

    /// Computes final integer bullet damage from `baseDamage` (and optional post-dodge burst).
    func scaledBulletDamage(base: Int32, dodgeAttackActive: Bool = false) -> Int32 {
        let burst = (dodgeAttackActive && hasDodgeAttack) ? 2.0 : 1.0
        return max(1, Int32((Double(base) * bulletDamageMultiplier * burst).rounded()))
    }

    /// Computes final integer incoming damage after defensive badge modifiers.
    func scaledIncomingDamage(raw: Int32) -> Int32 {
        max(1, Int32((Double(raw) * incomingDamageMultiplier).rounded()))
    }
}
