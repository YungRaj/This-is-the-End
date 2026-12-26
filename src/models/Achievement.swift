//
//  Achievement.swift
//  This is the End
//

import Foundation
import GameKit

enum GameAchievement: Int {
    case oneHundredCoins
    case oneThousandCoins
    case tenThousandCoins
    case fiftyKills
    case twoHundredFiftyKills
    case oneThousandKills
    case tenThousandKills
    case oneThousandShotsFired
    case tenThousandShotsFired
    case oneHundredThousandShotsFired
    case oneMillionShotsFired
    case tenBadgesUsed
    case twentyFiveBadgesUsed
    case oneHundredBadgesUsed
}

class Achievement: GKAchievement, @unchecked Sendable {
    var achievement: GameAchievement = .oneHundredCoins

    override init(identifier: String) {
        super.init(identifier: identifier)
        setUpAchievement(withIdentifier: identifier)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUpAchievement(withIdentifier: identifier)
    }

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
