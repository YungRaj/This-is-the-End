//
//  GameData.swift
//  This is the End
//

import Foundation

/// Snapshot of a save slot's state taken at level start so tapping "Replay" on Level Complete
/// rolls back score, coins, lives, health, kills, shots, and pickups cleanly with no farming exploit.
struct LevelStartSnapshot: Equatable {
    let worlds: Int32
    let levels: Int32
    let lives: Int32
    let health: Int32
    let score: Int32
    let coins: Int32
    let kills: Int32
    let shotsFired: Int32
    let powerUpCount: Int
    let badgeCount: Int
    let walletCoins: Int
}

/// Persistent save-slot model representing a player's progression, HUD statistics, and collected items.
///
/// Five slots (`0` through `4`) are supported and stored as `GameData0`–`GameData4` in `NSDocumentDirectory`
/// using `NSSecureCoding`. Mutating HUD-backed properties (`worlds`, `levels`, `lives`, `health`, `score`, `coins`)
/// automatically broadcasts corresponding `NotificationCenter` updates for ``GameInfoPanel``.
class GameData: NSObject, NSSecureCoding {
    private static let worldsKey = "worlds"
    private static let levelsKey = "levels"
    private static let livesKey = "lives"
    private static let healthKey = "health"
    private static let scoreKey = "score"
    private static let coinsKey = "coins"
    private static let killsKey = "kills"
    private static let shotsFiredKey = "shotsFired"
    private static let powerUpsKey = "powerUps"
    private static let badgesKey = "badges"

    static var supportsSecureCoding: Bool { true }

    /// `true` if a persisted save file currently exists on disk for ``state``.
    var filePathExists: Bool = false
    /// Zero-based save slot index (`0...4`).
    var state: Int32 = 0

    /// Current world number (`1`-based); posts ``Foundation/Notification/Name/gameWorld`` on change.
    var worlds: Int32 = 1 {
        didSet {
            NotificationCenter.default.post(name: .gameWorld, object: NSNumber(value: worlds))
        }
    }

    /// Current level number within the world; posts ``Foundation/Notification/Name/gameLevel`` on change.
    var levels: Int32 = 1 {
        didSet {
            NotificationCenter.default.post(name: .gameLevel, object: NSNumber(value: levels))
        }
    }

    /// Remaining player lives; posts ``Foundation/Notification/Name/gameLives`` on change.
    var lives: Int32 = 5 {
        didSet {
            NotificationCenter.default.post(name: .gameLives, object: NSNumber(value: lives))
        }
    }

    /// Current player health (`0...100`); posts ``Foundation/Notification/Name/gameHealth`` on change.
    var health: Int32 = 100 {
        didSet {
            NotificationCenter.default.post(name: .gameHealth, object: NSNumber(value: health))
        }
    }

    /// Cumulative player score; posts ``Foundation/Notification/Name/gameScore`` on change.
    var score: Int32 = 0 {
        didSet {
            NotificationCenter.default.post(name: .gameScore, object: NSNumber(value: score))
        }
    }

    /// Collected coin balance; posts ``Foundation/Notification/Name/gameCoins`` on change.
    var coins: Int32 = 0 {
        didSet {
            NotificationCenter.default.post(name: .gameCoins, object: NSNumber(value: coins))
        }
    }

    /// Total enemies defeated in this save slot.
    var kills: Int32 = 0
    /// Total projectiles fired in this save slot.
    var shotsFired: Int32 = 0

    private var powerUps: [PowerUp] = []
    private var badges: [Badge] = []
    /// Pre-level snapshot captured when entering a stage so "Replay" restores all stats cleanly.
    private(set) var levelStartSnapshot: LevelStartSnapshot?

    override init() {
        super.init()
    }

    /// Decodes a saved ``GameData`` instance using `NSSecureCoding`.
    required init?(coder decoder: NSCoder) {
        super.init()
        worlds = decoder.decodeInt32(forKey: Self.worldsKey)
        levels = decoder.decodeInt32(forKey: Self.levelsKey)
        lives = decoder.containsValue(forKey: Self.livesKey) ? decoder.decodeInt32(forKey: Self.livesKey) : 5
        health = decoder.decodeInt32(forKey: Self.healthKey)
        score = decoder.decodeInt32(forKey: Self.scoreKey)
        coins = decoder.decodeInt32(forKey: Self.coinsKey)
        kills = decoder.decodeInt32(forKey: Self.killsKey)
        shotsFired = decoder.decodeInt32(forKey: Self.shotsFiredKey)

        let decodedPowerUps = decoder.decodeObject(
            of: [NSArray.self, NSMutableArray.self, PowerUp.self],
            forKey: Self.powerUpsKey
        ) as? [PowerUp]
        powerUps = decodedPowerUps ?? []

        let decodedBadges = decoder.decodeObject(
            of: [NSArray.self, NSMutableArray.self, Badge.self],
            forKey: Self.badgesKey
        ) as? [Badge]
        badges = decodedBadges ?? []
    }

    /// Encodes all stats and collected ``PowerUp``/``Badge`` arrays using `NSSecureCoding`.
    func encode(with encoder: NSCoder) {
        encoder.encode(worlds, forKey: Self.worldsKey)
        encoder.encode(levels, forKey: Self.levelsKey)
        encoder.encode(lives, forKey: Self.livesKey)
        encoder.encode(health, forKey: Self.healthKey)
        encoder.encode(score, forKey: Self.scoreKey)
        encoder.encode(coins, forKey: Self.coinsKey)
        encoder.encode(kills, forKey: Self.killsKey)
        encoder.encode(shotsFired, forKey: Self.shotsFiredKey)
        encoder.encode(powerUps as NSArray, forKey: Self.powerUpsKey)
        encoder.encode(badges as NSArray, forKey: Self.badgesKey)
    }

    /// Returns the archive path for save slot `state` in `NSDocumentDirectory`.
    /// - Parameter state: Save slot index (`0...4`).
    static func filePath(forState state: Int32) -> String {
        let docs = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        return (docs as NSString).appendingPathComponent("GameData\(state)")
    }

    /// Loads an existing save slot from disk or returns a freshly reset ``GameData`` instance.
    /// - Parameter state: Save slot index in `0...4`.
    /// - Returns: The loaded or default ``GameData``, or `nil` if `state` is out of range.
    static func loadInstance(withState state: Int32) -> GameData? {
        guard state >= 0 && state <= 4 else {
            return nil
        }

        if let data = try? Data(contentsOf: URL(fileURLWithPath: filePath(forState: state))) {
            let allowed: [AnyClass] = [GameData.self, NSArray.self, NSMutableArray.self, PowerUp.self, Badge.self]
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: allowed, from: data) as? GameData {
                decoded.filePathExists = true
                decoded.state = state
                return decoded
            }
        }

        let gameData = GameData()
        gameData.state = state
        gameData.filePathExists = false
        gameData.reset()
        return gameData
    }

    /// Appends a collected ``PowerUp`` to this save slot's inventory.
    func addPowerUp(_ powerUp: PowerUp) {
        powerUps.append(powerUp)
    }

    /// Appends a collected ``Badge`` to this save slot's inventory.
    func addBadge(_ badge: Badge) {
        badges.append(badge)
    }

    /// Removes a ``PowerUp`` from inventory and detaches it from its SpriteKit parent.
    func removePowerUp(_ powerUp: PowerUp) {
        powerUps.removeAll { $0 === powerUp }
        powerUp.removeFromParent()
    }

    /// Removes a ``Badge`` from inventory and detaches it from its SpriteKit parent.
    func removeBadge(_ badge: Badge) {
        badges.removeAll { $0 === badge }
        badge.removeFromParent()
    }

    /// Returns the total number of collected power-ups and badges combined.
    func numItems() -> Int {
        powerUps.count + badges.count
    }

    /// Returns the total number of collected badges.
    func numBadges() -> Int {
        badges.count
    }

    /// Returns the total number of collected power-ups.
    func numPowerUps() -> Int {
        powerUps.count
    }

    /// Counts how many collected badges match `badgeType`.
    func numBadges(ofType badgeType: BadgeType) -> Int {
        badges.filter { $0.type == badgeType }.count
    }

    /// Counts how many collected power-ups match `powerUpType`.
    func numPowerUps(ofType powerUpType: PowerUpType) -> Int {
        powerUps.filter { $0.type == powerUpType }.count
    }

    /// Captures the player's exact state before a level begins so replaying cannot farm stats or coins.
    func captureLevelStartSnapshot(wallet: StoreWallet = .shared) {
        levelStartSnapshot = LevelStartSnapshot(
            worlds: worlds,
            levels: levels,
            lives: lives,
            health: health,
            score: score,
            coins: coins,
            kills: kills,
            shotsFired: shotsFired,
            powerUpCount: powerUps.count,
            badgeCount: badges.count,
            walletCoins: wallet.coins
        )
    }

    /// Restores every stat, inventory count, and shared wallet coin balance to the captured pre-level snapshot.
    @discardableResult
    func restoreLevelStartSnapshot(wallet: StoreWallet = .shared) -> Bool {
        guard let snap = levelStartSnapshot else { return false }
        worlds = snap.worlds
        levels = snap.levels
        lives = snap.lives
        health = snap.health
        score = snap.score
        coins = snap.coins
        kills = snap.kills
        shotsFired = snap.shotsFired
        if powerUps.count > snap.powerUpCount {
            powerUps.removeLast(powerUps.count - snap.powerUpCount)
        }
        if badges.count > snap.badgeCount {
            badges.removeLast(badges.count - snap.badgeCount)
        }
        wallet.rollbackCoins(to: snap.walletCoins)
        return true
    }

    /// Resets all progression statistics and inventory to starting defaults.
    func reset() {
        worlds = 1
        lives = 5
        levels = 1
        health = 100
        score = 0
        coins = 0
        kills = 0
        shotsFired = 0
        badges = []
        powerUps = []
    }

    /// Archives and atomically saves this ``GameData`` to slot `state`.
    /// - Parameter state: Target save slot index (`0...4`).
    func save(toState state: Int32) {
        if let encoded = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true) {
            try? encoded.write(to: URL(fileURLWithPath: Self.filePath(forState: state)), options: .atomic)
            filePathExists = true
        }
    }

    /// Deletes the save file for slot `state` from disk and resets in-memory values.
    /// - Parameter state: Save slot index (`0...4`) to delete.
    func removeFilePath(atState state: Int32) {
        if (try? FileManager.default.removeItem(atPath: Self.filePath(forState: state))) != nil {
            filePathExists = false
            reset()
        }
    }
}
