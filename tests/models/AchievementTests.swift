//
//  AchievementTests.swift
//  This is the End
//

import XCTest
@testable import AppLib

final class AchievementTests: XCTestCase {
    func testAchievementMapsAllFourteenIdentifiers() {
        let cases: [(String, GameAchievement)] = [
            ("OneHundredCoins", .oneHundredCoins),
            ("OneThousandCoins", .oneThousandCoins),
            ("TenThousandCoins", .tenThousandCoins),
            ("FiftyKills", .fiftyKills),
            ("TwoHundredFiftyKills", .twoHundredFiftyKills),
            ("OneThousandKills", .oneThousandKills),
            ("TenThousandKills", .tenThousandKills),
            ("OneThousandShotsFired", .oneThousandShotsFired),
            ("TenThousandShotsFired", .tenThousandShotsFired),
            ("OneHundredThousandShotsFired", .oneHundredThousandShotsFired),
            ("OneMillionShotsFired", .oneMillionShotsFired),
            ("TenBadgesUsed", .tenBadgesUsed),
            ("TwentyFiveBadgesUsed", .twentyFiveBadgesUsed),
            ("OneHundredBadgesUsed", .oneHundredBadgesUsed),
        ]
        for (identifier, expected) in cases {
            let ach = Achievement(identifier: identifier)
            XCTAssertEqual(ach.achievement, expected, "Identifier \(identifier) mapped to wrong GameAchievement")
        }
    }
}
