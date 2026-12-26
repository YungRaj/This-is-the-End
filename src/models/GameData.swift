//
//  GameData.swift
//  This is the End
//

import Foundation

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

    var filePathExists: Bool = false
    var state: Int32 = 0

    var worlds: Int32 = 1 {
        didSet {
            NotificationCenter.default.post(name: .gameWorld, object: NSNumber(value: worlds))
        }
    }

    var levels: Int32 = 1 {
        didSet {
            NotificationCenter.default.post(name: .gameLevel, object: NSNumber(value: levels))
        }
    }

    var lives: Int32 = 5 {
        didSet {
            NotificationCenter.default.post(name: .gameLives, object: NSNumber(value: lives))
        }
    }

    var health: Int32 = 100 {
        didSet {
            NotificationCenter.default.post(name: .gameHealth, object: NSNumber(value: health))
        }
    }

    var score: Int32 = 0 {
        didSet {
            NotificationCenter.default.post(name: .gameScore, object: NSNumber(value: score))
        }
    }

    var coins: Int32 = 0 {
        didSet {
            NotificationCenter.default.post(name: .gameCoins, object: NSNumber(value: coins))
        }
    }

    var kills: Int32 = 0
    var shotsFired: Int32 = 0

    private var powerUps: [PowerUp] = []
    private var badges: [Badge] = []

    override init() {
        super.init()
    }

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

    static func filePath(forState state: Int32) -> String {
        let docs = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        return (docs as NSString).appendingPathComponent("GameData\(state)")
    }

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

    func addPowerUp(_ powerUp: PowerUp) {
        powerUps.append(powerUp)
    }

    func addBadge(_ badge: Badge) {
        badges.append(badge)
    }

    func removePowerUp(_ powerUp: PowerUp) {
        powerUps.removeAll { $0 === powerUp }
        powerUp.removeFromParent()
    }

    func removeBadge(_ badge: Badge) {
        badges.removeAll { $0 === badge }
        badge.removeFromParent()
    }

    func numItems() -> Int {
        powerUps.count + badges.count
    }

    func numBadges() -> Int {
        badges.count
    }

    func numPowerUps() -> Int {
        powerUps.count
    }

    func numBadges(ofType badgeType: BadgeType) -> Int {
        badges.filter { $0.type == badgeType }.count
    }

    func numPowerUps(ofType powerUpType: PowerUpType) -> Int {
        powerUps.filter { $0.type == powerUpType }.count
    }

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

    func save(toState state: Int32) {
        if let encoded = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true) {
            try? encoded.write(to: URL(fileURLWithPath: Self.filePath(forState: state)), options: .atomic)
            filePathExists = true
        }
    }

    func removeFilePath(atState state: Int32) {
        if (try? FileManager.default.removeItem(atPath: Self.filePath(forState: state))) != nil {
            filePathExists = false
            reset()
        }
    }
}
