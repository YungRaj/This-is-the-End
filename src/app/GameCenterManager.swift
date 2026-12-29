//
//  GameCenterManager.swift
//  This is the End
//

import Foundation
import GameKit
import UIKit

/// Centralized GameKit / Game Center coordinator handling player authentication,
/// leaderboard score submission, cumulative achievement progress reporting across all 14
/// ``GameAchievement`` milestones, and native Game Center dashboard presentation.
@MainActor
final class GameCenterManager: NSObject, GKGameCenterControllerDelegate {
    static let shared = GameCenterManager()

    /// Fallback leaderboard identifier if App Store Connect hasn't returned a default leaderboard yet.
    static let fallbackLeaderboardID = "com.YungRaj.ThisIsTheEnd.highscores"

    private let defaults: UserDefaults
    private let coinsKey = "tite.gc.lifetimeCoins"
    private let killsKey = "tite.gc.lifetimeKills"
    private let shotsKey = "tite.gc.lifetimeShots"
    private let badgesKey = "tite.gc.lifetimeBadges"
    private let reportedKey = "tite.gc.reportedPercents"

    private(set) var isAuthenticated: Bool = false
    private(set) var defaultLeaderboardID: String = GameCenterManager.fallbackLeaderboardID

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        super.init()
    }

    // MARK: - Lifetime Cumulative Stats

    var lifetimeCoins: Int { defaults.integer(forKey: coinsKey) }
    var lifetimeKills: Int { defaults.integer(forKey: killsKey) }
    var lifetimeShotsFired: Int { defaults.integer(forKey: shotsKey) }
    var lifetimeBadges: Int { defaults.integer(forKey: badgesKey) }

    func statCount(for category: AchievementCategory) -> Int {
        switch category {
        case .coins: return lifetimeCoins
        case .kills: return lifetimeKills
        case .shotsFired: return lifetimeShotsFired
        case .badges: return lifetimeBadges
        }
    }

    // MARK: - Authentication

    /// Authenticates `GKLocalPlayer.local`, loads the default leaderboard identifier, and updates `rootVC?.gameCenterEnabled`.
    func authenticate(presentingFrom presenter: UIViewController?, rootVC: TITEViewController?) {
        guard !ProcessInfo.processInfo.arguments.contains("--record-demo") else { return }

        let localPlayer = GKLocalPlayer.local
        localPlayer.authenticateHandler = { [weak self, weak presenter, weak rootVC] viewController, _ in
            Task { @MainActor [weak self, weak presenter, weak rootVC] in
                guard let self else { return }
                if let viewController {
                    presenter?.present(viewController, animated: true)
                } else if GKLocalPlayer.local.isAuthenticated {
                    self.isAuthenticated = true
                    rootVC?.gameCenterEnabled = true
                    GKLocalPlayer.local.loadDefaultLeaderboardIdentifier { [weak self] identifier, _ in
                        Task { @MainActor [weak self] in
                            if let identifier, !identifier.isEmpty {
                                self?.defaultLeaderboardID = identifier
                            }
                        }
                    }
                    self.flushPendingAchievements()
                } else {
                    self.isAuthenticated = false
                    rootVC?.gameCenterEnabled = false
                }
            }
        }
    }

    // MARK: - Stat Recording & Incremental Achievement Reporting

    /// Increments lifetime stats and returns any newly progressed ``Achievement`` objects
    /// (reporting them to Game Center when authenticated).
    @discardableResult
    func record(
        coins: Int = 0,
        kills: Int = 0,
        shotsFired: Int = 0,
        badges: Int = 0,
        reportToGameCenter: Bool = true
    ) -> [Achievement] {
        if coins > 0 { defaults.set(lifetimeCoins + coins, forKey: coinsKey) }
        if kills > 0 { defaults.set(lifetimeKills + kills, forKey: killsKey) }
        if shotsFired > 0 { defaults.set(lifetimeShotsFired + shotsFired, forKey: shotsKey) }
        if badges > 0 { defaults.set(lifetimeBadges + badges, forKey: badgesKey) }

        let updates = computeAchievementUpdates()
        if reportToGameCenter && !updates.isEmpty {
            report(updates)
        }
        return updates
    }

    /// Computes all ``Achievement`` milestones whose `percentComplete` has advanced since last reported.
    func computeAchievementUpdates() -> [Achievement] {
        var reported = (defaults.dictionary(forKey: reportedKey) as? [String: Double]) ?? [:]
        var updates: [Achievement] = []

        for milestone in GameAchievement.allCases {
            let count = statCount(for: milestone.category)
            let pct = milestone.percentComplete(for: count)
            guard pct > 0 else { continue }

            let prev = reported[milestone.identifier] ?? 0.0
            // Report when crossing 100% or advancing by at least 5% to avoid noisy micro-reports.
            if (pct >= 100.0 && prev < 100.0) || (pct - prev >= 5.0) {
                let ach = Achievement(identifier: milestone.identifier)
                ach.percentComplete = pct
                ach.showsCompletionBanner = true
                updates.append(ach)
                reported[milestone.identifier] = pct
            }
        }

        if !updates.isEmpty {
            defaults.set(reported, forKey: reportedKey)
        }
        return updates
    }

    /// Re-reports any milestones with progress > 0 upon authentication.
    func flushPendingAchievements() {
        guard isAuthenticated, GKLocalPlayer.local.isAuthenticated else { return }
        var batch: [GKAchievement] = []
        for milestone in GameAchievement.allCases {
            let pct = milestone.percentComplete(for: statCount(for: milestone.category))
            guard pct > 0 else { continue }
            let ach = Achievement(identifier: milestone.identifier)
            ach.percentComplete = pct
            ach.showsCompletionBanner = true
            batch.append(ach)
        }
        guard !batch.isEmpty else { return }
        GKAchievement.report(batch) { _ in }
    }

    private func report(_ achievements: [Achievement]) {
        guard isAuthenticated, GKLocalPlayer.local.isAuthenticated else { return }
        GKAchievement.report(achievements) { _ in }
    }

    // MARK: - Leaderboard Score Submission

    /// Submits `score` to the active Game Center leaderboard (iOS 14+ `GKLeaderboard.submitScore`).
    func submitScore(_ score: Int) {
        guard score > 0, isAuthenticated, GKLocalPlayer.local.isAuthenticated else { return }
        guard !ProcessInfo.processInfo.arguments.contains("--record-demo") else { return }

        let leaderboardID = defaultLeaderboardID
        GKLeaderboard.submitScore(
            score,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [leaderboardID]
        ) { _ in }
    }

    // MARK: - Dashboard Presentation

    /// Presents the native Game Center dashboard (`leaderboards` or `achievements`) if authenticated,
    /// returning `true` when presented or `false` if the player is not signed in to Game Center.
    @discardableResult
    func presentDashboard(
        from presenter: UIViewController,
        state: GKGameCenterViewControllerState = .default
    ) -> Bool {
        guard GKLocalPlayer.local.isAuthenticated else { return false }
        let gcVC = GKGameCenterViewController(state: state)
        gcVC.gameCenterDelegate = self
        presenter.present(gcVC, animated: true)
        return true
    }

    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in
            gameCenterViewController.dismiss(animated: true)
        }
    }

    /// Resets stored lifetime counters and reported progress (used in unit tests).
    func resetStats() {
        defaults.removeObject(forKey: coinsKey)
        defaults.removeObject(forKey: killsKey)
        defaults.removeObject(forKey: shotsKey)
        defaults.removeObject(forKey: badgesKey)
        defaults.removeObject(forKey: reportedKey)
    }
}
