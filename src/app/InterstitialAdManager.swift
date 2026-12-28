//
//  InterstitialAdManager.swift
//  This is the End
//

import UIKit
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

/// Manages interstitial ads triggered every ``frequency`` transition events
/// (`Next Level`, `Quit`, `Save`, `Save and Quit`).
///
/// Automatically uses `GADInterstitialAd` when Google Mobile Ads is linked, and falls back
/// to a short retro interstitial modal in Simulator / local builds. Suppressed during `--record-demo`.
@MainActor
final class InterstitialAdManager {
    static let shared = InterstitialAdManager()

    /// Google AdMob official iOS test Interstitial Ad Unit ID.
    static let testAdUnitID = "ca-app-pub-3940256099942544/4411468910"

    /// Show an interstitial every 5 transition events.
    static let frequency = 5

    private let defaults: UserDefaults
    private let counterKey = "tite.interstitial.transitionCount"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Total recorded transition events so far.
    var transitionCount: Int {
        defaults.integer(forKey: counterKey)
    }

    /// Increments the transition counter and returns `true` on every 5th event (unless `--record-demo` is active).
    @discardableResult
    func recordTransitionEvent(ignoreDemoFlag: Bool = false) -> Bool {
        if !ignoreDemoFlag && ProcessInfo.processInfo.arguments.contains("--record-demo") {
            return false
        }
        let next = defaults.integer(forKey: counterKey) + 1
        defaults.set(next, forKey: counterKey)
        return (next % Self.frequency) == 0
    }

    /// Resets the transition counter (used in unit tests).
    func resetCounter() {
        defaults.removeObject(forKey: counterKey)
    }

    /// Records a transition event and presents an interstitial on every 5th event before running `onContinue`.
    func maybePresentInterstitial(from presenter: UIViewController?, onContinue: @escaping () -> Void) {
        guard let presenter, recordTransitionEvent() else {
            onContinue()
            return
        }

        #if canImport(GoogleMobileAds)
        GADInterstitialAd.load(withAdUnitID: Self.testAdUnitID, request: GADRequest()) { ad, error in
            guard error == nil, let ad else {
                onContinue()
                return
            }
            let delegate = InterstitialDismissRelay(onDismiss: onContinue)
            ad.fullScreenContentDelegate = delegate
            objc_setAssociatedObject(ad, &InterstitialDismissRelay.assocKey, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            ad.present(fromRootViewController: presenter)
        }
        #else
        let adVC = RetroInterstitialAdVC(durationSeconds: 3, onDismiss: onContinue)
        adVC.modalPresentationStyle = .overFullScreen
        adVC.modalTransitionStyle = .crossDissolve
        presenter.present(adVC, animated: true)
        #endif
    }
}

#if canImport(GoogleMobileAds)
private final class InterstitialDismissRelay: NSObject, GADFullScreenContentDelegate {
    static var assocKey: UInt8 = 0
    private let onDismiss: () -> Void
    init(onDismiss: @escaping () -> Void) { self.onDismiss = onDismiss }
    func adDidDismissFullScreenContent(_ ad: GADFullScreenPresentingAd) { onDismiss() }
    func ad(_ ad: GADFullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { onDismiss() }
}
#endif

/// Compact retro interstitial fallback modal used when the Google Mobile Ads binary SDK is not linked.
private final class RetroInterstitialAdVC: UIViewController {
    private var remainingSeconds: Int
    private let onDismiss: () -> Void
    private var timer: Timer?
    private let countdownLabel = UILabel()
    private let continueButton = UIButton(type: .custom)

    init(durationSeconds: Int, onDismiss: @escaping () -> Void) {
        self.remainingSeconds = max(1, durationSeconds)
        self.onDismiss = onDismiss
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.92)

        let size = UIScreen.main.bounds.size
        let cardW = size.width * 0.58
        let cardH = size.height * 0.56
        let card = UIView(frame: CGRect(
            x: (size.width - cardW) * 0.5,
            y: (size.height - cardH) * 0.5,
            width: cardW,
            height: cardH
        ))
        card.backgroundColor = UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 1.0)
        card.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
        card.layer.borderWidth = 2.5
        view.addSubview(card)

        let header = RetroScanlineFont.imageView("INTERMISSION AD", height: max(18, cardH * 0.16), color: RetroScanlineFont.neonGreen, scanlines: 9)
        header.frame = CGRect(x: cardW * 0.08, y: cardH * 0.14, width: cardW * 0.84, height: cardH * 0.20)
        card.addSubview(header)

        countdownLabel.frame = CGRect(x: 16, y: cardH * 0.44, width: cardW - 32, height: cardH * 0.20)
        countdownLabel.font = UIFont(name: "Courier-Bold", size: max(14, cardH * 0.11))
        countdownLabel.textColor = .white
        countdownLabel.textAlignment = .center
        card.addSubview(countdownLabel)

        let btnW = cardW * 0.44
        let btnH = cardH * 0.20
        continueButton.frame = CGRect(x: (cardW - btnW) * 0.5, y: cardH * 0.70, width: btnW, height: btnH)
        continueButton.backgroundColor = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1.0)
        continueButton.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
        continueButton.layer.borderWidth = 1.8
        continueButton.titleLabel?.font = UIFont(name: "Courier-Bold", size: max(12, btnH * 0.48))
        continueButton.setTitleColor(RetroScanlineFont.neonGreen, for: .normal)
        continueButton.addTarget(self, action: #selector(handleContinue), for: .touchUpInside)
        card.addSubview(continueButton)

        updateUI()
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
        }
        updateUI()
    }

    private func updateUI() {
        if remainingSeconds <= 0 {
            countdownLabel.text = "READY TO CONTINUE"
            continueButton.setTitle("CONTINUE", for: .normal)
            continueButton.isEnabled = true
            continueButton.alpha = 1.0
        } else {
            countdownLabel.text = "CONTINUING IN \(remainingSeconds)s..."
            continueButton.setTitle("WAIT (\(remainingSeconds)s)", for: .normal)
            continueButton.isEnabled = false
            continueButton.alpha = 0.55
        }
    }

    @objc private func handleContinue() {
        timer?.invalidate()
        timer = nil
        dismiss(animated: true) { [onDismiss] in
            onDismiss()
        }
    }
}
