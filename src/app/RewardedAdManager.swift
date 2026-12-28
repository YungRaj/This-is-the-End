//
//  RewardedAdManager.swift
//  This is the End
//

import AccessibilityID
import UIKit
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

/// Rewards granted after watching a full rewarded ad — intentionally smaller than paid IAP packs.
enum RewardedAdReward: Equatable {
    /// Free coin reward (50 coins vs. 250+ coins in paid IAP packs).
    case coins(Int)
    /// Single power-up reward (1x vs. 5x in paid IAP packs).
    case powerUp(PowerUpType, Int)

    /// Standard rewarded-ad coin payout.
    static let standardCoinReward = 50
    /// Standard rewarded-ad power-up payout.
    static let standardPowerUpCount = 1

    var title: String {
        switch self {
        case .coins(let amount):
            return "+\(amount) COINS"
        case .powerUp(let type, let count):
            let name = StoreCatalog.powerUps.first(where: { $0.type == type })?.title ?? type.assetName.uppercased()
            return "+\(count) \(name)"
        }
    }
}

/// Outcome of presenting a rewarded ad.
enum RewardedAdResult: Equatable {
    case rewarded(message: String)
    case dismissedEarly
    case dailyLimitReached(limit: Int)
    case failed(message: String)
}

/// Manages rewarded video ads for the Store.
///
/// Uses Google Mobile Ads (`GADRewardedAd`) automatically when the SDK is linked, and falls back
/// to a self-contained retro countdown ad modal in Simulator / local builds so the full reward
/// flow can be tested end-to-end without network credentials.
@MainActor
final class RewardedAdManager {
    static let shared = RewardedAdManager()

    /// Google AdMob official test Rewarded Ad Unit ID (matches `GADApplicationIdentifier` in `Info.plist`).
    static let testAdUnitID = "ca-app-pub-3940256099942544/1712485313"

    /// Maximum rewarded ads allowed per calendar day to keep the economy balanced.
    static let dailyAdLimit = 10

    private let defaults: UserDefaults
    private let countKey = "tite.rewardedAds.dailyCount"
    private let dayKey = "tite.rewardedAds.dayStamp"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Number of rewarded ads already completed today.
    var adsWatchedToday: Int {
        syncDayStamp()
        return defaults.integer(forKey: countKey)
    }

    /// Remaining rewarded ads available today.
    var remainingAdsToday: Int {
        max(0, Self.dailyAdLimit - adsWatchedToday)
    }

    /// Applies `reward` into `wallet`, increments today's counter, and returns a status banner string.
    @discardableResult
    func grantReward(_ reward: RewardedAdReward, wallet: StoreWallet = .shared) -> String {
        syncDayStamp()
        defaults.set(defaults.integer(forKey: countKey) + 1, forKey: countKey)

        switch reward {
        case .coins(let amount):
            wallet.addCoins(amount)
            return "AD REWARD: +\(amount) COINS!"
        case .powerUp(let type, let count):
            wallet.grantPowerUp(type, count: count)
            let name = StoreCatalog.powerUps.first(where: { $0.type == type })?.title ?? type.assetName.uppercased()
            return "AD REWARD: +\(count) \(name)!"
        }
    }

    /// Resets daily ad watch counters (used for unit tests).
    func resetDailyLimit() {
        defaults.removeObject(forKey: countKey)
        defaults.removeObject(forKey: dayKey)
    }

    /// Presents a rewarded ad from `presenter` and invokes `completion` with the outcome.
    func presentRewardedAd(
        from presenter: UIViewController,
        reward: RewardedAdReward,
        wallet: StoreWallet = .shared,
        completion: @escaping (RewardedAdResult) -> Void
    ) {
        guard remainingAdsToday > 0 else {
            completion(.dailyLimitReached(limit: Self.dailyAdLimit))
            return
        }

        #if canImport(GoogleMobileAds)
        GADRewardedAd.load(withAdUnitID: Self.testAdUnitID, request: GADRequest()) { [weak self, weak presenter] ad, error in
            guard let self, let presenter else { return }
            if let error {
                completion(.failed(message: error.localizedDescription.uppercased()))
                return
            }
            guard let ad else {
                completion(.failed(message: "AD UNAVAILABLE"))
                return
            }
            ad.present(fromRootViewController: presenter) {
                let msg = self.grantReward(reward, wallet: wallet)
                completion(.rewarded(message: msg))
            }
        }
        #else
        let adVC = RetroRewardedAdVC(reward: reward, durationSeconds: 5) { [weak self] completed in
            guard let self else { return }
            if completed {
                let msg = self.grantReward(reward, wallet: wallet)
                completion(.rewarded(message: msg))
            } else {
                completion(.dismissedEarly)
            }
        }
        adVC.modalPresentationStyle = .overFullScreen
        adVC.modalTransitionStyle = .crossDissolve
        presenter.present(adVC, animated: true)
        #endif
    }

    private func syncDayStamp() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        if defaults.string(forKey: dayKey) != today {
            defaults.set(today, forKey: dayKey)
            defaults.set(0, forKey: countKey)
        }
    }
}

/// Self-contained retro arcade rewarded-ad modal used when the Google Mobile Ads binary SDK is not linked.
private final class RetroRewardedAdVC: UIViewController {
    private let reward: RewardedAdReward
    private var remainingSeconds: Int
    private let onFinish: (Bool) -> Void

    private var timer: Timer?
    private var didComplete = false
    private let countdownLabel = UILabel()
    private let closeButton = UIButton(type: .custom)

    init(reward: RewardedAdReward, durationSeconds: Int, onFinish: @escaping (Bool) -> Void) {
        self.reward = reward
        self.remainingSeconds = max(1, durationSeconds)
        self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.92)

        let size = UIScreen.main.bounds.size
        let cardW = size.width * 0.62
        let cardH = size.height * 0.64
        let card = UIView(frame: CGRect(
            x: (size.width - cardW) * 0.5,
            y: (size.height - cardH) * 0.5,
            width: cardW,
            height: cardH
        ))
        card.backgroundColor = UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 1.0)
        card.layer.borderColor = UIColor.cyan.cgColor
        card.layer.borderWidth = 2.5
        view.addSubview(card)

        let header = RetroScanlineFont.imageView("SPONSORED AD", height: max(18, cardH * 0.14), color: .cyan, scanlines: 9)
        header.frame = CGRect(x: cardW * 0.08, y: cardH * 0.10, width: cardW * 0.84, height: cardH * 0.18)
        card.addSubview(header)

        let rewardView = RetroScanlineFont.imageView("REWARD: \(reward.title)", height: max(16, cardH * 0.13), color: .yellow, scanlines: 9)
        rewardView.frame = CGRect(x: cardW * 0.08, y: cardH * 0.34, width: cardW * 0.84, height: cardH * 0.16)
        card.addSubview(rewardView)

        countdownLabel.frame = CGRect(x: 16, y: cardH * 0.54, width: cardW - 32, height: cardH * 0.18)
        countdownLabel.font = UIFont(name: "Courier-Bold", size: max(14, cardH * 0.10))
        countdownLabel.textColor = .white
        countdownLabel.textAlignment = .center
        card.addSubview(countdownLabel)

        let btnW = cardW * 0.44
        let btnH = cardH * 0.18
        closeButton.frame = CGRect(x: (cardW - btnW) * 0.5, y: cardH * 0.76, width: btnW, height: btnH)
        closeButton.backgroundColor = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1.0)
        closeButton.layer.borderColor = UIColor.orange.cgColor
        closeButton.layer.borderWidth = 1.8
        closeButton.titleLabel?.font = UIFont(name: "Courier-Bold", size: max(12, btnH * 0.46))
        closeButton.setTitleColor(.orange, for: .normal)
        closeButton.accessibilityIdentifier = AccessibilityID.Store.adCloseButton
        closeButton.addTarget(self, action: #selector(handleClose), for: .touchUpInside)
        card.addSubview(closeButton)

        updateCountdownUI()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
    }

    deinit {
        timer?.invalidate()
    }

    private func tick() {
        remainingSeconds -= 1
        if remainingSeconds <= 0 {
            timer?.invalidate()
            timer = nil
            didComplete = true
            SoundEngine.shared.play(.coin)
        }
        updateCountdownUI()
    }

    private func updateCountdownUI() {
        if didComplete {
            countdownLabel.text = "REWARD READY!"
            countdownLabel.textColor = RetroScanlineFont.neonGreen
            closeButton.setTitle("CLAIM \(reward.title)", for: .normal)
            closeButton.setTitleColor(RetroScanlineFont.neonGreen, for: .normal)
            closeButton.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
        } else {
            countdownLabel.text = "WATCHING AD... \(remainingSeconds)s"
            countdownLabel.textColor = .white
            closeButton.setTitle("SKIP (NO REWARD)", for: .normal)
        }
    }

    @objc private func handleClose() {
        timer?.invalidate()
        timer = nil
        let granted = didComplete
        dismiss(animated: true) { [onFinish] in
            onFinish(granted)
        }
    }
}
