//
//  Achievement.swift
//  This is the End
//

import Foundation
import GameKit

/// Stat category tracked for a ``GameAchievement`` milestone.
enum AchievementCategory: Equatable {
    case coins
    case kills
    case shotsFired
    case badges
}

/// Enumeration of all 14 Game Center achievement milestones supported by the game.
enum GameAchievement: Int, CaseIterable {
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

    /// Canonical Game Center achievement identifier string.
    var identifier: String {
        switch self {
        case .oneHundredCoins: return "OneHundredCoins"
        case .oneThousandCoins: return "OneThousandCoins"
        case .tenThousandCoins: return "TenThousandCoins"
        case .fiftyKills: return "FiftyKills"
        case .twoHundredFiftyKills: return "TwoHundredFiftyKills"
        case .oneThousandKills: return "OneThousandKills"
        case .tenThousandKills: return "TenThousandKills"
        case .oneThousandShotsFired: return "OneThousandShotsFired"
        case .tenThousandShotsFired: return "TenThousandShotsFired"
        case .oneHundredThousandShotsFired: return "OneHundredThousandShotsFired"
        case .oneMillionShotsFired: return "OneMillionShotsFired"
        case .tenBadgesUsed: return "TenBadgesUsed"
        case .twentyFiveBadgesUsed: return "TwentyFiveBadgesUsed"
        case .oneHundredBadgesUsed: return "OneHundredBadgesUsed"
        }
    }

    /// Which cumulative gameplay stat drives this milestone.
    var category: AchievementCategory {
        switch self {
        case .oneHundredCoins, .oneThousandCoins, .tenThousandCoins:
            return .coins
        case .fiftyKills, .twoHundredFiftyKills, .oneThousandKills, .tenThousandKills:
            return .kills
        case .oneThousandShotsFired, .tenThousandShotsFired, .oneHundredThousandShotsFired, .oneMillionShotsFired:
            return .shotsFired
        case .tenBadgesUsed, .twentyFiveBadgesUsed, .oneHundredBadgesUsed:
            return .badges
        }
    }

    /// Cumulative stat count required to reach 100% completion.
    var targetCount: Int {
        switch self {
        case .oneHundredCoins: return 100
        case .oneThousandCoins: return 1_000
        case .tenThousandCoins: return 10_000
        case .fiftyKills: return 50
        case .twoHundredFiftyKills: return 250
        case .oneThousandKills: return 1_000
        case .tenThousandKills: return 10_000
        case .oneThousandShotsFired: return 1_000
        case .tenThousandShotsFired: return 10_000
        case .oneHundredThousandShotsFired: return 100_000
        case .oneMillionShotsFired: return 1_000_000
        case .tenBadgesUsed: return 10
        case .twentyFiveBadgesUsed: return 25
        case .oneHundredBadgesUsed: return 100
        }
    }

    /// Computes Game Center `percentComplete` (`0.0...100.0`) for `currentCount`.
    func percentComplete(for currentCount: Int) -> Double {
        guard currentCount > 0, targetCount > 0 else { return 0.0 }
        return min(100.0, (Double(currentCount) / Double(targetCount)) * 100.0)
    }

    /// Reverse lookup from a Game Center string identifier.
    static func from(identifier: String) -> GameAchievement? {
        allCases.first { $0.identifier == identifier }
    }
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
        if let mapped = GameAchievement.from(identifier: identifier) {
            achievement = mapped
        }
    }
}
