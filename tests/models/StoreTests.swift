//
//  StoreTests.swift
//  This is the End
//

import Foundation
import XCTest
@testable import AppLib

final class StoreTests: XCTestCase {
    private func makeTempWallet() -> (StoreWallet, URL) {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("StoreWalletTest-\(UUID().uuidString).json")
        return (StoreWallet(storageURL: url), url)
    }

    func testStoreCatalogCoversAllPowerUpsBadgesAndUniqueProductIDs() {
        XCTAssertEqual(StoreCatalog.coinPacks.count, 4)
        XCTAssertEqual(Set(StoreCatalog.powerUps.map(\.type)), Set(PowerUpType.allCases))
        XCTAssertEqual(Set(StoreCatalog.badges.map(\.type)), Set(BadgeType.allCases))

        let allIDs = StoreCatalog.allProductIDs
        XCTAssertEqual(allIDs.count, Set(allIDs).count, "StoreKit product IDs must be unique")

        for item in StoreCatalog.powerUps {
            XCTAssertGreaterThan(item.coinPrice, 0)
            XCTAssertGreaterThan(item.iapQuantity, 0)
        }
        for item in StoreCatalog.badges {
            XCTAssertGreaterThan(item.coinPrice, 0)
        }
    }

    func testStoreWalletBuyPowerUpAndBadgeWithCoinsAndPersist() {
        let (wallet, url) = makeTempWallet()
        defer { try? FileManager.default.removeItem(at: url) }

        let medkit = StoreCatalog.powerUps.first { $0.type == .health }!
        let attackBadge = StoreCatalog.badges.first { $0.type == .attack }!

        // Insufficient funds rejected cleanly
        XCTAssertFalse(wallet.buyPowerUpWithCoins(medkit))
        XCTAssertFalse(wallet.buyBadgeWithCoins(attackBadge))

        wallet.addCoins(100)
        XCTAssertEqual(wallet.coins, 100)

        // Buy Medkit with coins
        XCTAssertTrue(wallet.buyPowerUpWithCoins(medkit))
        XCTAssertEqual(wallet.coins, 100 - medkit.coinPrice)
        XCTAssertEqual(wallet.powerUpCount(for: .health), 1)

        // Buy Attack+ badge with coins (cannot double-buy)
        XCTAssertTrue(wallet.buyBadgeWithCoins(attackBadge))
        XCTAssertTrue(wallet.ownsBadge(.attack))
        XCTAssertEqual(wallet.coins, 100 - medkit.coinPrice - attackBadge.coinPrice)
        XCTAssertFalse(wallet.buyBadgeWithCoins(attackBadge))

        // Reload from disk and verify full persistence
        let reloaded = StoreWallet(storageURL: url)
        XCTAssertEqual(reloaded.coins, wallet.coins)
        XCTAssertEqual(reloaded.powerUpCount(for: .health), 1)
        XCTAssertTrue(reloaded.ownsBadge(.attack))

        // Consume power-up
        XCTAssertTrue(reloaded.consumePowerUp(.health))
        XCTAssertEqual(reloaded.powerUpCount(for: .health), 0)
        XCTAssertFalse(reloaded.consumePowerUp(.health))
    }

    func testStoreWalletFulfillProductGrantsCoinsPowerUpsAndBadges() {
        let (wallet, url) = makeTempWallet()
        defer { try? FileManager.default.removeItem(at: url) }

        let coinPack = StoreCatalog.coinPacks[0]
        XCTAssertNotNil(wallet.fulfillProduct(id: coinPack.productID))
        XCTAssertEqual(wallet.coins, coinPack.coinAmount)

        let shieldPack = StoreCatalog.powerUps.first { $0.type == .defense }!
        XCTAssertNotNil(wallet.fulfillProduct(id: shieldPack.productID))
        XCTAssertEqual(wallet.powerUpCount(for: .defense), shieldPack.iapQuantity)

        let godBadge = StoreCatalog.badges.first { $0.type == .god }!
        XCTAssertNotNil(wallet.fulfillProduct(id: godBadge.productID))
        XCTAssertTrue(wallet.ownsBadge(.god))

        XCTAssertNil(wallet.fulfillProduct(id: "com.YungRaj.ThisIsTheEnd.unknown"))
    }
}
