//
//  Achievement.swift
//  This is the End
//

import Foundation
import GameKit

/// Enumeration of all 14 Game Center achievement milestones supported by the game.
enum GameAchievement: Int {
    /// Collected 100 coins.
    case oneHundredCoins
    /// Collected 1,000 coins.
    case oneThousandCoins
    /// Collected 10,000 coins.
    case tenThousandCoins
    /// Defeated 50 enemies.
    case fiftyKills
    /// Defeated 250 enemies.
    case twoHundredFiftyKills
    /// Defeated 1,000 enemies.
    case oneThousandKills
    /// Defeated 10,000 enemies.
    case tenThousandKills
    /// Fired 1,000 shots.
    case oneThousandShotsFired
    /// Fired 10,000 shots.
    case tenThousandShotsFired
    /// Fired 100,000 shots.
    case oneHundredThousandShotsFired
    /// Fired 1,000,000 shots.
    case oneMillionShotsFired
    /// Used 10 badges.
    case tenBadgesUsed
    /// Used 25 badges.
    case twentyFiveBadgesUsed
    /// Used 100 badges.
    case oneHundredBadgesUsed
}

/// `GKAchievement` subclass that maps Game Center identifier strings onto strongly-typed ``GameAchievement`` values.
class Achievement: GKAchievement, @unchecked Sendable {
    /// Strongly-typed achievement milestone corresponding to `identifier`.
    var achievement: GameAchievement = .oneHundredCoins

    /// Creates an achievement with a Game Center identifier string.
    /// - Parameter identifier: The Game Center achievement identifier (e.g., `"OneHundredCoins"`).
    override init(identifier: String) {
        super.init(identifier: identifier)
        setUpAchievement(withIdentifier: identifier)
    }

    /// Decodes a persisted achievement and restores its ``achievement`` enum value.
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUpAchievement(withIdentifier: identifier)
    }

    /// Maps a Game Center string identifier to its corresponding ``GameAchievement`` case.
    private func setUpAchievement(withIdentifier identifier: String) {
        switch identifier {
        case "OneHundredCoins": achievement = .oneHundredCoins
        case "OneThousandCoins": achievement = .oneThousandCoins
        case "TenThousandCoins": achievement = .tenThousandCoins
        case "FiftyKills": achievement = .fiftyKills
        case "TwoHundredFiftyKills": achievement = .twoHundredFiftyKills
        case "OneThousandKills": achievement = .oneThousandKills
        case "TenThousandKills": achievement = .tenThousandKills
        case "OneThousandShotsFired": achievement = .oneThousandShotsFired
        case "TenThousandShotsFired": achievement = .tenThousandShotsFired
        case "OneHundredThousandShotsFired": achievement = .oneHundredThousandShotsFired
        case "OneMillionShotsFired": achievement = .oneMillionShotsFired
        case "TenBadgesUsed": achievement = .tenBadgesUsed
        case "TwentyFiveBadgesUsed": achievement = .twentyFiveBadgesUsed
        case "OneHundredBadgesUsed": achievement = .oneHundredBadgesUsed
        default: break
        }
    }
}
