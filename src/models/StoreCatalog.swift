//
//  StoreCatalog.swift
//  This is the End
//

import Foundation

/// Product categories shown in the 3-tab retro Store.
enum StoreSection: Int, CaseIterable {
    case coins = 0
    case powerUps = 1
    case badges = 2

    var title: String {
        switch self {
        case .coins: return "COINS"
        case .powerUps: return "POWER-UPS"
        case .badges: return "BADGES"
        }
    }
}

/// Real-money StoreKit 2 coin pack offering.
struct CoinPackItem: Equatable {
    let productID: String
    let title: String
    let subtitle: String
    let coinAmount: Int
    let fallbackPrice: String
}

/// Power-up store entry purchasable with either in-game coins or a cheap StoreKit 2 IAP pack.
struct PowerUpStoreItem: Equatable {
    let type: PowerUpType
    let productID: String
    let title: String
    let subtitle: String
    let coinPrice: Int
    let iapQuantity: Int
    let fallbackPrice: String
}

/// Badge store entry purchasable with either in-game coins or a cheap StoreKit 2 IAP unlock.
struct BadgeStoreItem: Equatable {
    let type: BadgeType
    let productID: String
    let title: String
    let subtitle: String
    let coinPrice: Int
    let fallbackPrice: String
}

/// Canonical catalog of all affordable StoreKit 2 IAPs and in-game coin items.
enum StoreCatalog {
    static let bundlePrefix = "com.YungRaj.ThisIsTheEnd"

    static let coinPacks: [CoinPackItem] = [
        CoinPackItem(
            productID: "\(bundlePrefix).coins.250",
            title: "250 COINS",
            subtitle: "Starter pouch for quick gear",
            coinAmount: 250,
            fallbackPrice: "$0.99"
        ),
        CoinPackItem(
            productID: "\(bundlePrefix).coins.750",
            title: "750 COINS",
            subtitle: "Squad supply crate",
            coinAmount: 750,
            fallbackPrice: "$1.99"
        ),
        CoinPackItem(
            productID: "\(bundlePrefix).coins.2000",
            title: "2000 COINS",
            subtitle: "Commander war chest",
            coinAmount: 2000,
            fallbackPrice: "$2.99"
        ),
        CoinPackItem(
            productID: "\(bundlePrefix).coins.5000",
            title: "5000 COINS",
            subtitle: "Full campaign vault",
            coinAmount: 5000,
            fallbackPrice: "$4.99"
        ),
    ]

    static let powerUps: [PowerUpStoreItem] = [
        PowerUpStoreItem(
            type: .health,
            productID: "\(bundlePrefix).powerup.health.3pk",
            title: "MEDKIT",
            subtitle: "Restores +35 HP in combat",
            coinPrice: 25,
            iapQuantity: 5,
            fallbackPrice: "$0.99"
        ),
        PowerUpStoreItem(
            type: .attack,
            productID: "\(bundlePrefix).powerup.attack.3pk",
            title: "PLASMA RIFLE",
            subtitle: "2x rapid-fire rifle upgrade",
            coinPrice: 40,
            iapQuantity: 5,
            fallbackPrice: "$0.99"
        ),
        PowerUpStoreItem(
            type: .defense,
            productID: "\(bundlePrefix).powerup.defense.3pk",
            title: "ENERGY SHIELD",
            subtitle: "Absorbs 2 enemy or spike hits",
            coinPrice: 35,
            iapQuantity: 5,
            fallbackPrice: "$0.99"
        ),
        PowerUpStoreItem(
            type: .jump,
            productID: "\(bundlePrefix).powerup.jump.3pk",
            title: "HYPER JUMP",
            subtitle: "15s super leap boost",
            coinPrice: 30,
            iapQuantity: 5,
            fallbackPrice: "$0.99"
        ),
        PowerUpStoreItem(
            type: .run,
            productID: "\(bundlePrefix).powerup.run.3pk",
            title: "TURBO SPEED",
            subtitle: "15s sprint speed boost",
            coinPrice: 30,
            iapQuantity: 5,
            fallbackPrice: "$0.99"
        ),
    ]

    static let badges: [BadgeStoreItem] = [
        BadgeStoreItem(type: .attack, productID: "\(bundlePrefix).badge.attack", title: "ATTACK+", subtitle: "Permanent +15% blaster power", coinPrice: 60, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .aUpDDown, productID: "\(bundlePrefix).badge.aupddown", title: "GLASS CANNON", subtitle: "Higher attack, lighter armor", coinPrice: 75, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .dUpADown, productID: "\(bundlePrefix).badge.dupadown", title: "IRON WALL", subtitle: "Extra armor, lower fire power", coinPrice: 75, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .closeCall, productID: "\(bundlePrefix).badge.closecall", title: "CLOSE CALL", subtitle: "Dodge chance at low HP", coinPrice: 80, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .dodgeAttack, productID: "\(bundlePrefix).badge.dodgeattack", title: "COUNTER SHOT", subtitle: "Bonus burst after dodging", coinPrice: 90, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .lastStand, productID: "\(bundlePrefix).badge.laststand", title: "LAST STAND", subtitle: "Survive fatal hit with 1 HP", coinPrice: 120, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .health, productID: "\(bundlePrefix).badge.health", title: "MAX HEALTH", subtitle: "Boosts starting vitality", coinPrice: 70, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .restoreHealth, productID: "\(bundlePrefix).badge.restorehealth", title: "AUTO REGEN", subtitle: "Slowly recovers HP per stage", coinPrice: 110, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .coin, productID: "\(bundlePrefix).badge.coin", title: "COIN MAGNET", subtitle: "Bonus coins from pickups", coinPrice: 80, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .plusPUpTime, productID: "\(bundlePrefix).badge.pluspuptime", title: "OVERCLOCK", subtitle: "Extends power-up duration", coinPrice: 85, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .downEnemyA, productID: "\(bundlePrefix).badge.downenemya", title: "JAMMER", subtitle: "Weakens enemy attack power", coinPrice: 100, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .run, productID: "\(bundlePrefix).badge.run", title: "SPRINTER", subtitle: "Faster base movement speed", coinPrice: 65, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .jump, productID: "\(bundlePrefix).badge.jump", title: "SKY LEAP", subtitle: "Higher base jump impulse", coinPrice: 65, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .jumpAttack, productID: "\(bundlePrefix).badge.jumpattack", title: "STOMP CRUSH", subtitle: "Double damage on stomp", coinPrice: 95, fallbackPrice: "$0.99"),
        BadgeStoreItem(type: .god, productID: "\(bundlePrefix).badge.god", title: "GOD MODE", subtitle: "Ultimate Storm Six mastery", coinPrice: 250, fallbackPrice: "$1.99"),
    ]

    /// All StoreKit 2 product identifiers registered across Coins, Power-Ups, and Badges.
    static var allProductIDs: [String] {
        coinPacks.map(\.productID) + powerUps.map(\.productID) + badges.map(\.productID)
    }
}
