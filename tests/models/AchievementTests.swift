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
            XCTAssertEqual(expected.identifier, identifier)
            XCTAssertGreaterThan(expected.targetCount, 0)
        }
    }

    func testGameAchievementPercentProgressClampsAtOneHundred() {
        XCTAssertEqual(GameAchievement.oneHundredCoins.percentComplete(for: 0), 0.0, accuracy: 0.001)
        XCTAssertEqual(GameAchievement.oneHundredCoins.percentComplete(for: 50), 50.0, accuracy: 0.001)
        XCTAssertEqual(GameAchievement.oneHundredCoins.percentComplete(for: 250), 100.0, accuracy: 0.001)
        XCTAssertEqual(GameAchievement.fiftyKills.percentComplete(for: 25), 50.0, accuracy: 0.001)
    }

    @MainActor
    func testGameCenterManagerTracksLifetimeStatsAndDeduplicatesAchievementReports() {
        let suiteName = "AchievementTests.GameCenter.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let gc = GameCenterManager(defaults: defaults)
        gc.resetStats()

        // Record 50 kills -> completes FiftyKills (100%) and progresses TwoHundredFiftyKills (20%)
        let firstUpdates = gc.record(kills: 50, reportToGameCenter: false)
        XCTAssertEqual(gc.lifetimeKills, 50)
        XCTAssertTrue(firstUpdates.contains(where: { $0.achievement == .fiftyKills && $0.percentComplete == 100.0 }))
        XCTAssertTrue(firstUpdates.contains(where: { $0.achievement == .twoHundredFiftyKills && abs($0.percentComplete - 20.0) < 0.01 }))

        // Calling compute again with no new stats should emit zero duplicate updates
        let duplicateUpdates = gc.computeAchievementUpdates()
        XCTAssertTrue(duplicateUpdates.isEmpty)

        // Record 100 coins and 10 badges -> unlocks OneHundredCoins and TenBadgesUsed
        let secondUpdates = gc.record(coins: 100, badges: 10, reportToGameCenter: false)
        XCTAssertTrue(secondUpdates.contains(where: { $0.achievement == .oneHundredCoins && $0.percentComplete == 100.0 }))
        XCTAssertTrue(secondUpdates.contains(where: { $0.achievement == .tenBadgesUsed && $0.percentComplete == 100.0 }))
    }
}
