//
//  StoreWallet.swift
//  This is the End
//

import Foundation

extension Notification.Name {
    /// Posted whenever ``StoreWallet`` balances or owned items change.
    static let storeWalletDidChange = Notification.Name("storeWalletDidChange")
}

/// Shared account-wide wallet and store inventory persisted across all 5 save slots.
///
/// Tracks the player's shared coin balance, consumable power-up stock, and permanently unlocked badges.
final class StoreWallet {
    static let shared = StoreWallet()

    private struct Snapshot: Codable {
        var coins: Int
        var powerUps: [Int: Int]
        var badges: [Int]
    }

    private let storageURL: URL
    private(set) var coins: Int = 0
    private(set) var powerUpCounts: [PowerUpType: Int] = [:]
    private(set) var ownedBadges: Set<BadgeType> = []

    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.storageURL = docs.appendingPathComponent("StoreWallet.json")
        }
        load()
    }

    // MARK: - Coins

    func addCoins(_ amount: Int) {
        guard amount > 0 else { return }
        coins += amount
        saveAndNotify()
    }

    @discardableResult
    func spendCoins(_ amount: Int) -> Bool {
        guard amount > 0, coins >= amount else { return false }
        coins -= amount
        saveAndNotify()
        return true
    }

    /// Rolls the shared coin balance back to `targetCoins` if it grew during a replayed level.
    func rollbackCoins(to targetCoins: Int) {
        let clamped = max(0, targetCoins)
        if coins > clamped {
            coins = clamped
            saveAndNotify()
        }
    }

    // MARK: - Power-Ups

    func powerUpCount(for type: PowerUpType) -> Int {
        powerUpCounts[type, default: 0]
    }

    func grantPowerUp(_ type: PowerUpType, count: Int = 1) {
        guard count > 0 else { return }
        powerUpCounts[type, default: 0] += count
        saveAndNotify()
    }

    @discardableResult
    func consumePowerUp(_ type: PowerUpType) -> Bool {
        let current = powerUpCounts[type, default: 0]
        guard current > 0 else { return false }
        powerUpCounts[type] = current - 1
        saveAndNotify()
        return true
    }

    @discardableResult
    func buyPowerUpWithCoins(_ item: PowerUpStoreItem) -> Bool {
        guard spendCoins(item.coinPrice) else { return false }
        grantPowerUp(item.type, count: 1)
        return true
    }

    // MARK: - Badges

    func ownsBadge(_ type: BadgeType) -> Bool {
        ownedBadges.contains(type)
    }

    func unlockBadge(_ type: BadgeType) {
        let inserted = ownedBadges.insert(type).inserted
        if inserted {
            Task { @MainActor in _ = GameCenterManager.shared.record(badges: 1) }
        }
        saveAndNotify()
    }

    @discardableResult
    func buyBadgeWithCoins(_ item: BadgeStoreItem) -> Bool {
        guard !ownsBadge(item.type) else { return false }
        guard spendCoins(item.coinPrice) else { return false }
        unlockBadge(item.type)
        return true
    }

    // MARK: - Product Fulfillment

    /// Grants the reward corresponding to a verified StoreKit 2 `productID`.
    @discardableResult
    func fulfillProduct(id productID: String) -> String? {
        if let coinPack = StoreCatalog.coinPacks.first(where: { $0.productID == productID }) {
            addCoins(coinPack.coinAmount)
            return "+\(coinPack.coinAmount) COINS ADDED!"
        }
        if let powerUp = StoreCatalog.powerUps.first(where: { $0.productID == productID }) {
            grantPowerUp(powerUp.type, count: powerUp.iapQuantity)
            return "+\(powerUp.iapQuantity) \(powerUp.title) ADDED!"
        }
        if let badge = StoreCatalog.badges.first(where: { $0.productID == productID }) {
            unlockBadge(badge.type)
            return "\(badge.title) UNLOCKED!"
        }
        return nil
    }

    /// Resets all wallet coins and owned items (used for testing).
    func reset() {
        coins = 0
        powerUpCounts = [:]
        ownedBadges = []
        try? FileManager.default.removeItem(at: storageURL)
        NotificationCenter.default.post(name: .storeWalletDidChange, object: self)
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            return
        }
        coins = max(0, snap.coins)
        powerUpCounts = [:]
        for (raw, count) in snap.powerUps where count > 0 {
            if let type = PowerUpType(rawValue: raw) {
                powerUpCounts[type] = count
            }
        }
        ownedBadges = Set(snap.badges.compactMap { BadgeType(rawValue: $0) })
    }

    private func saveAndNotify() {
        var rawPowerUps: [Int: Int] = [:]
        for (type, count) in powerUpCounts where count > 0 {
            rawPowerUps[type.rawValue] = count
        }
        let snap = Snapshot(
            coins: coins,
            powerUps: rawPowerUps,
            badges: ownedBadges.map(\.rawValue).sorted()
        )
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: storageURL, options: .atomic)
        }
        NotificationCenter.default.post(name: .storeWalletDidChange, object: self)
    }
}
