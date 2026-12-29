//
//  StoreViewController.swift
//  This is the End
//

import AccessibilityID
import StoreKit
import UIKit

/// Retro 3-tab arcade Store overlay (`COINS` | `POWER-UPS` | `BADGES`) styled with
/// ``RetroScanlineFont``, `button.png`, and `heightborder.png` chrome, backed by
/// ``StoreWallet`` (shared across all 5 save slots) and ``StoreKitManager`` (StoreKit 2).
class StoreViewController: UIViewController {
    private let backButton = UIButton(type: .custom)
    private let restoreButton = UIButton(type: .custom)
    private let coinBalanceLabel = UILabel()
    private var tabButtons: [UIButton] = []
    private let contentPanel = UIView()
    private let scrollView = UIScrollView()
    private let statusLabel = UILabel()

    private var activeSection: StoreSection = .coins
    private var line1 = CALayer()
    private var line2 = CALayer()
    private var line3 = CALayer()
    private var line4 = CALayer()

    private var coinBuyMap: [UIButton: () -> Void] = [:]
    private var iapBuyMap: [UIButton: String] = [:]
    private var adRewardMap: [UIButton: RewardedAdReward] = [:]

    init() {
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func loadView() {
        view = UIView(frame: UIScreen.main.bounds)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpView()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(walletDidChange),
            name: .storeWalletDidChange,
            object: nil
        )

        Task { @MainActor [weak self] in
            await StoreKitManager.shared.loadProducts()
            self?.renderActiveSection()
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func setUpView() {
        view.backgroundColor = UIColor(red: 0.14, green: 0.15, blue: 0.17, alpha: 1.0)

        let buttonImg = UIImage(named: "button.png")
        let backImg = UIImage(named: "back.png")?.cgImage
        let borderImg = Bundle.main.path(forResource: "heightborder", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        for line in [line1, line2, line3, line4] {
            line.anchorPoint = .zero
            line.contents = borderImg
        }

        let screen = view.bounds
        let size = screen.size
        var borderFrame = CGRect(x: 0, y: 0, width: screen.width, height: screen.height / (screen.width / (55.0 / 2.0)))

        line1.frame = borderFrame
        borderFrame.origin = CGPoint(x: screen.width, y: 0)
        line2.frame = borderFrame
        line2.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)

        borderFrame.origin = CGPoint(x: screen.width, y: screen.height)
        line3.frame = borderFrame
        line3.transform = CATransform3DMakeRotation(.pi, 0, 0, 1)

        borderFrame.origin = CGPoint(x: 0, y: screen.height)
        line4.frame = borderFrame
        line4.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

        view.layer.addSublayer(line2)
        view.layer.addSublayer(line4)
        view.layer.addSublayer(line1)
        view.layer.addSublayer(line3)

        // Back button (top-left)
        backButton.frame = CGRect(x: size.width * 0.055, y: size.height * 0.062, width: size.width * 0.125, height: size.height * 0.115)
        backButton.setBackgroundImage(buttonImg, for: .normal)
        backButton.accessibilityIdentifier = AccessibilityID.Store.backButton
        backButton.addTarget(self, action: #selector(handleBack), for: .touchUpInside)
        view.addSubview(backButton)

        let btnSize = backButton.frame.size
        let backText = CALayer()
        backText.frame = CGRect(x: btnSize.width / 6, y: btnSize.height / 4, width: btnSize.width / 1.5, height: btnSize.height / 2)
        backText.contents = backImg
        backButton.layer.addSublayer(backText)

        // Neon-green scanline header: "STORE"
        let headerH = max(24, size.height * 0.082)
        let headerView = RetroScanlineFont.imageView("STORE", height: headerH, color: RetroScanlineFont.neonGreen)
        headerView.frame = CGRect(
            x: size.width * 0.22,
            y: size.height * 0.065,
            width: size.width * 0.34,
            height: headerH * 1.15
        )
        view.addSubview(headerView)

        // Shared coin wallet pill (top-right, left of Restore)
        let coinBoxFrame = CGRect(x: size.width * 0.58, y: size.height * 0.068, width: size.width * 0.21, height: size.height * 0.105)
        let coinBox = UIView(frame: coinBoxFrame)
        coinBox.backgroundColor = UIColor(red: 0.10, green: 0.12, blue: 0.15, alpha: 1.0)
        coinBox.layer.borderColor = UIColor.yellow.cgColor
        coinBox.layer.borderWidth = 1.8
        view.addSubview(coinBox)

        let coinIcon = UIImageView(image: UIImage(named: "Coin1.png"))
        coinIcon.contentMode = .scaleAspectFit
        coinIcon.layer.magnificationFilter = .nearest
        coinIcon.frame = CGRect(x: coinBoxFrame.height * 0.18, y: coinBoxFrame.height * 0.16, width: coinBoxFrame.height * 0.68, height: coinBoxFrame.height * 0.68)
        coinBox.addSubview(coinIcon)

        coinBalanceLabel.frame = CGRect(
            x: coinIcon.frame.maxX + 6,
            y: 0,
            width: coinBoxFrame.width - coinIcon.frame.maxX - 10,
            height: coinBoxFrame.height
        )
        coinBalanceLabel.font = UIFont(name: "Courier-Bold", size: max(13, coinBoxFrame.height * 0.44))
        coinBalanceLabel.textColor = .yellow
        coinBalanceLabel.textAlignment = .right
        coinBalanceLabel.adjustsFontSizeToFitWidth = true
        coinBalanceLabel.minimumScaleFactor = 0.65
        coinBalanceLabel.accessibilityIdentifier = AccessibilityID.Store.coinBalance
        coinBox.addSubview(coinBalanceLabel)

        // Restore Purchases button (top-right)
        restoreButton.frame = CGRect(x: size.width * 0.805, y: size.height * 0.062, width: size.width * 0.14, height: size.height * 0.115)
        restoreButton.setBackgroundImage(buttonImg, for: .normal)
        restoreButton.accessibilityIdentifier = AccessibilityID.Store.restoreButton
        restoreButton.addTarget(self, action: #selector(handleRestore), for: .touchUpInside)
        let restoreLbl = RetroScanlineFont.imageView("RESTORE", height: max(11, restoreButton.bounds.height * 0.36), color: .cyan, scanlines: 9)
        restoreLbl.frame = CGRect(x: restoreButton.bounds.width * 0.08, y: restoreButton.bounds.height * 0.28, width: restoreButton.bounds.width * 0.84, height: restoreButton.bounds.height * 0.44)
        restoreLbl.isUserInteractionEnabled = false
        restoreButton.addSubview(restoreLbl)
        view.addSubview(restoreButton)

        // 3 Retro Tab Buttons (COINS | POWER-UPS | BADGES)
        let tabY = size.height * 0.195
        let tabH = size.height * 0.102
        let totalTabW = size.width * 0.84
        let tabGap = size.width * 0.02
        let tabW = (totalTabW - tabGap * 2) / 3.0
        let tabStartX = (size.width - totalTabW) * 0.5

        tabButtons = []
        for (idx, section) in StoreSection.allCases.enumerated() {
            let btn = UIButton(type: .custom)
            btn.tag = idx
            btn.frame = CGRect(x: tabStartX + CGFloat(idx) * (tabW + tabGap), y: tabY, width: tabW, height: tabH)
            btn.setBackgroundImage(buttonImg, for: .normal)
            btn.accessibilityIdentifier = AccessibilityID.Store.tab(idx)
            btn.accessibilityLabel = section.title
            btn.addTarget(self, action: #selector(handleTabTap(_:)), for: .touchUpInside)

            let lblImg = RetroScanlineFont.render(section.title, height: max(12, tabH * 0.44), color: RetroScanlineFont.neonGreen, scanlines: 9)
            let lblView = UIImageView(image: lblImg)
            lblView.contentMode = .scaleAspectFit
            lblView.frame = CGRect(x: tabW * 0.08, y: tabH * 0.24, width: tabW * 0.84, height: tabH * 0.52)
            lblView.isUserInteractionEnabled = false
            btn.addSubview(lblView)

            view.addSubview(btn)
            tabButtons.append(btn)
        }

        // Main retro arcade content panel
        contentPanel.frame = CGRect(
            x: size.width * 0.08,
            y: size.height * 0.32,
            width: size.width * 0.84,
            height: size.height * 0.595
        )
        contentPanel.backgroundColor = UIColor(red: 0.20, green: 0.22, blue: 0.25, alpha: 0.96)
        contentPanel.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
        contentPanel.layer.borderWidth = 2.5
        view.addSubview(contentPanel)

        let bannerH: CGFloat = max(20, contentPanel.bounds.height * 0.115)
        scrollView.frame = CGRect(
            x: 0,
            y: 0,
            width: contentPanel.bounds.width,
            height: contentPanel.bounds.height - bannerH
        )
        scrollView.showsVerticalScrollIndicator = true
        scrollView.alwaysBounceVertical = true
        scrollView.accessibilityIdentifier = AccessibilityID.Store.scrollView
        contentPanel.addSubview(scrollView)

        statusLabel.frame = CGRect(
            x: 8,
            y: contentPanel.bounds.height - bannerH,
            width: contentPanel.bounds.width - 16,
            height: bannerH
        )
        statusLabel.font = UIFont(name: "Courier-Bold", size: max(11, bannerH * 0.52))
        statusLabel.textColor = RetroScanlineFont.neonGreen
        statusLabel.textAlignment = .center
        statusLabel.adjustsFontSizeToFitWidth = true
        statusLabel.minimumScaleFactor = 0.7
        statusLabel.text = "SHARED WALLET ACTIVE ACROSS ALL 5 SAVE SLOTS"
        statusLabel.accessibilityIdentifier = AccessibilityID.Store.statusBanner
        contentPanel.addSubview(statusLabel)

        refreshCoinBalance()
        selectSection(.coins)
    }

    private func refreshCoinBalance() {
        coinBalanceLabel.text = "\(StoreWallet.shared.coins) C"
    }

    @objc private func walletDidChange() {
        DispatchQueue.main.async { [weak self] in
            self?.refreshCoinBalance()
            self?.renderActiveSection()
        }
    }

    private func selectSection(_ section: StoreSection) {
        activeSection = section
        for (idx, btn) in tabButtons.enumerated() {
            let selected = (idx == section.rawValue)
            btn.isSelected = selected
            btn.layer.borderWidth = selected ? 2.5 : 0.0
            btn.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
            if let lbl = btn.subviews.first(where: { $0 is UIImageView }) as? UIImageView {
                lbl.image = RetroScanlineFont.render(
                    StoreSection.allCases[idx].title,
                    height: max(12, btn.bounds.height * 0.44),
                    color: selected ? .white : RetroScanlineFont.neonGreen,
                    scanlines: 9
                )
            }
        }
        scrollView.setContentOffset(.zero, animated: false)
        renderActiveSection()
    }

    private func renderActiveSection() {
        scrollView.subviews.forEach { $0.removeFromSuperview() }
        coinBuyMap.removeAll()
        iapBuyMap.removeAll()
        adRewardMap.removeAll()

        let pw = scrollView.bounds.width
        let padX = pw * 0.024
        let padY: CGFloat = 10
        let gapX = pw * 0.02
        let gapY: CGFloat = 10
        let cols = 2
        let cardW = (pw - padX * 2 - gapX) / CGFloat(cols)
        let cardH = max(72, scrollView.bounds.height * 0.44)

        let count: Int
        switch activeSection {
        case .coins:
            let remaining = RewardedAdManager.shared.remainingAdsToday
            let adRewardAmount = RewardedAdReward.standardCoinReward
            count = StoreCatalog.coinPacks.count + 1

            let adFrame = cardFrame(index: 0, cols: cols, padX: padX, padY: padY, gapX: gapX, gapY: gapY, cardW: cardW, cardH: cardH)
            let adCard = makeStoreCard(
                frame: adFrame,
                iconName: "Coin1.png",
                title: "FREE +\(adRewardAmount) COINS",
                subtitle: "Watch a short ad (\(remaining)/\(RewardedAdManager.dailyAdLimit) left today)",
                accent: .cyan,
                badgeText: "FREE AD",
                coinActionTitle: nil,
                onCoinTap: nil,
                adActionTitle: remaining > 0 ? "WATCH AD (+\(adRewardAmount) C)" : "DAILY LIMIT REACHED",
                adReward: remaining > 0 ? .coins(adRewardAmount) : nil,
                adAccessibilityID: AccessibilityID.Store.watchAdCoinsButton,
                iapActionTitle: nil,
                iapProductID: nil
            )
            scrollView.addSubview(adCard)

            for (idx, item) in StoreCatalog.coinPacks.enumerated() {
                let frame = cardFrame(index: idx + 1, cols: cols, padX: padX, padY: padY, gapX: gapX, gapY: gapY, cardW: cardW, cardH: cardH)
                let price = StoreKitManager.shared.displayPrice(for: item.productID, fallback: item.fallbackPrice)
                let card = makeStoreCard(
                    frame: frame,
                    iconName: "Coin1.png",
                    title: item.title,
                    subtitle: item.subtitle,
                    accent: .yellow,
                    badgeText: nil,
                    coinActionTitle: nil,
                    onCoinTap: nil,
                    adActionTitle: nil,
                    adReward: nil,
                    adAccessibilityID: nil,
                    iapActionTitle: price,
                    iapProductID: item.productID
                )
                scrollView.addSubview(card)
            }

        case .powerUps:
            let remaining = RewardedAdManager.shared.remainingAdsToday
            count = StoreCatalog.powerUps.count
            for (idx, item) in StoreCatalog.powerUps.enumerated() {
                let frame = cardFrame(index: idx, cols: cols, padX: padX, padY: padY, gapX: gapX, gapY: gapY, cardW: cardW, cardH: cardH)
                let owned = StoreWallet.shared.powerUpCount(for: item.type)
                let price = StoreKitManager.shared.displayPrice(for: item.productID, fallback: item.fallbackPrice)
                let card = makeStoreCard(
                    frame: frame,
                    iconName: "\(item.type.assetName)1.png",
                    title: item.title,
                    subtitle: item.subtitle,
                    accent: .cyan,
                    badgeText: "OWNED: \(owned)",
                    coinActionTitle: "\(item.coinPrice) C",
                    onCoinTap: { [weak self] in
                        if StoreWallet.shared.buyPowerUpWithCoins(item) {
                            SoundEngine.shared.play(.powerUp)
                            self?.showStatus("+1 \(item.title) PURCHASED!", color: RetroScanlineFont.neonGreen)
                        } else {
                            SoundEngine.shared.play(.hurt)
                            self?.showStatus("NEED \(item.coinPrice) COINS FOR \(item.title)", color: .orange)
                        }
                    },
                    adActionTitle: remaining > 0 ? "AD +\(RewardedAdReward.standardPowerUpCount)" : nil,
                    adReward: remaining > 0 ? .powerUp(item.type, RewardedAdReward.standardPowerUpCount) : nil,
                    adAccessibilityID: nil,
                    iapActionTitle: "\(item.iapQuantity)x \(price)",
                    iapProductID: item.productID
                )
                scrollView.addSubview(card)
            }

        case .badges:
            count = StoreCatalog.badges.count
            for (idx, item) in StoreCatalog.badges.enumerated() {
                let frame = cardFrame(index: idx, cols: cols, padX: padX, padY: padY, gapX: gapX, gapY: gapY, cardW: cardW, cardH: cardH)
                let owned = StoreWallet.shared.ownsBadge(item.type)
                let price = StoreKitManager.shared.displayPrice(for: item.productID, fallback: item.fallbackPrice)
                let card = makeStoreCard(
                    frame: frame,
                    iconName: "\(item.type.assetName).png",
                    title: item.title,
                    subtitle: item.subtitle,
                    accent: item.type == .god ? .yellow : RetroScanlineFont.neonGreen,
                    badgeText: owned ? "UNLOCKED" : nil,
                    coinActionTitle: owned ? nil : "\(item.coinPrice) C",
                    onCoinTap: owned ? nil : { [weak self] in
                        if StoreWallet.shared.buyBadgeWithCoins(item) {
                            SoundEngine.shared.play(.levelComplete)
                            self?.showStatus("\(item.title) BADGE UNLOCKED!", color: RetroScanlineFont.neonGreen)
                        } else {
                            SoundEngine.shared.play(.hurt)
                            self?.showStatus("NEED \(item.coinPrice) COINS FOR \(item.title)", color: .orange)
                        }
                    },
                    adActionTitle: nil,
                    adReward: nil,
                    adAccessibilityID: nil,
                    iapActionTitle: owned ? nil : price,
                    iapProductID: owned ? nil : item.productID
                )
                scrollView.addSubview(card)
            }
        }

        let rows = (count + cols - 1) / cols
        let contentH = padY * 2 + CGFloat(rows) * cardH + CGFloat(max(0, rows - 1)) * gapY
        scrollView.contentSize = CGSize(width: pw, height: max(scrollView.bounds.height + 1, contentH))
    }

    private func cardFrame(index: Int, cols: Int, padX: CGFloat, padY: CGFloat, gapX: CGFloat, gapY: CGFloat, cardW: CGFloat, cardH: CGFloat) -> CGRect {
        let c = index % cols
        let r = index / cols
        return CGRect(
            x: padX + CGFloat(c) * (cardW + gapX),
            y: padY + CGFloat(r) * (cardH + gapY),
            width: cardW,
            height: cardH
        )
    }

    private func makeStoreCard(
        frame: CGRect,
        iconName: String,
        title: String,
        subtitle: String,
        accent: UIColor,
        badgeText: String?,
        coinActionTitle: String?,
        onCoinTap: (() -> Void)?,
        adActionTitle: String?,
        adReward: RewardedAdReward?,
        adAccessibilityID: String?,
        iapActionTitle: String?,
        iapProductID: String?
    ) -> UIView {
        let card = UIView(frame: frame)
        card.backgroundColor = UIColor(red: 0.13, green: 0.15, blue: 0.18, alpha: 1.0)
        card.layer.borderColor = accent.withAlphaComponent(0.65).cgColor
        card.layer.borderWidth = 1.5

        let w = frame.width
        let h = frame.height
        let iconSize = min(h * 0.62, w * 0.19)
        let iconView = UIImageView(image: UIImage(named: iconName))
        iconView.contentMode = .scaleAspectFit
        iconView.layer.magnificationFilter = .nearest
        iconView.frame = CGRect(x: 8, y: (h - iconSize) * 0.5, width: iconSize, height: iconSize)
        card.addSubview(iconView)

        let textX = iconView.frame.maxX + 8
        let textW = w - textX - 8

        let titleH = max(11, h * 0.24)
        let titleImg = RetroScanlineFont.render(title, height: titleH, color: accent, scanlines: 9)
        let drawW = min(textW * 0.68, titleImg.size.width)
        let scale = titleImg.size.width > (textW * 0.68) ? ((textW * 0.68) / titleImg.size.width) : 1.0
        let titleView = UIImageView(image: titleImg)
        titleView.contentMode = .scaleAspectFit
        titleView.frame = CGRect(x: textX, y: 6, width: drawW, height: max(10, titleImg.size.height * scale))
        card.addSubview(titleView)

        if let badgeText {
            let ownedLbl = UILabel(frame: CGRect(x: w - textW * 0.34 - 8, y: 6, width: textW * 0.34, height: max(12, h * 0.22)))
            ownedLbl.text = badgeText
            ownedLbl.font = UIFont(name: "Courier-Bold", size: max(9, h * 0.15))
            ownedLbl.textColor = .yellow
            ownedLbl.textAlignment = .right
            ownedLbl.adjustsFontSizeToFitWidth = true
            card.addSubview(ownedLbl)
        }

        let sub = UILabel(frame: CGRect(x: textX, y: h * 0.33, width: textW, height: h * 0.26))
        sub.text = subtitle
        sub.font = UIFont(name: "Courier-Bold", size: max(9, h * 0.155))
        sub.textColor = UIColor(white: 0.88, alpha: 1.0)
        sub.numberOfLines = 1
        sub.adjustsFontSizeToFitWidth = true
        sub.minimumScaleFactor = 0.68
        card.addSubview(sub)

        let btnY = h * 0.62
        let btnH = h * 0.31
        var actionButtons: [UIButton] = []

        if let coinTitle = coinActionTitle, let onCoinTap {
            let coinBtn = makePriceButton(frame: .zero, title: coinTitle, tint: .yellow)
            coinBtn.addTarget(self, action: #selector(handleCoinBuy(_:)), for: .touchUpInside)
            coinBuyMap[coinBtn] = onCoinTap
            actionButtons.append(coinBtn)
        }

        if let adTitle = adActionTitle {
            let adBtn = makePriceButton(frame: .zero, title: adTitle, tint: .cyan)
            adBtn.accessibilityIdentifier = adAccessibilityID
            if let adReward {
                adBtn.addTarget(self, action: #selector(handleWatchAd(_:)), for: .touchUpInside)
                adRewardMap[adBtn] = adReward
            } else {
                adBtn.isEnabled = false
                adBtn.alpha = 0.5
            }
            actionButtons.append(adBtn)
        }

        if let iapTitle = iapActionTitle, let productID = iapProductID {
            let iapBtn = makePriceButton(frame: .zero, title: iapTitle, tint: RetroScanlineFont.neonGreen)
            iapBtn.addTarget(self, action: #selector(handleIAPBuy(_:)), for: .touchUpInside)
            iapBuyMap[iapBtn] = productID
            actionButtons.append(iapBtn)
        }

        if !actionButtons.isEmpty {
            let gap: CGFloat = 5
            let totalGap = gap * CGFloat(actionButtons.count - 1)
            let eachW = (textW - totalGap) / CGFloat(actionButtons.count)
            for (idx, btn) in actionButtons.enumerated() {
                btn.frame = CGRect(x: textX + CGFloat(idx) * (eachW + gap), y: btnY, width: eachW, height: btnH)
                btn.titleLabel?.font = UIFont(name: "Courier-Bold", size: max(9, btnH * (actionButtons.count >= 3 ? 0.46 : 0.54)))
                card.addSubview(btn)
            }
        } else {
            let unlockedLbl = UILabel(frame: CGRect(x: textX, y: btnY, width: textW, height: btnH))
            unlockedLbl.text = "READY IN WALLET"
            unlockedLbl.font = UIFont(name: "Courier-Bold", size: max(10, btnH * 0.52))
            unlockedLbl.textColor = RetroScanlineFont.neonGreen
            unlockedLbl.textAlignment = .center
            unlockedLbl.backgroundColor = UIColor(red: 0.0, green: 0.25, blue: 0.0, alpha: 0.55)
            unlockedLbl.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
            unlockedLbl.layer.borderWidth = 1.0
            card.addSubview(unlockedLbl)
        }

        return card
    }

    private func makePriceButton(frame: CGRect, title: String, tint: UIColor) -> UIButton {
        let btn = UIButton(type: .custom)
        btn.frame = frame
        btn.backgroundColor = UIColor(red: 0.09, green: 0.11, blue: 0.14, alpha: 1.0)
        btn.layer.borderColor = tint.cgColor
        btn.layer.borderWidth = 1.4
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(tint, for: .normal)
        btn.titleLabel?.font = UIFont(name: "Courier-Bold", size: max(10, frame.height * 0.54))
        btn.titleLabel?.adjustsFontSizeToFitWidth = true
        btn.titleLabel?.minimumScaleFactor = 0.65
        return btn
    }

    private func showStatus(_ message: String, color: UIColor) {
        statusLabel.text = message
        statusLabel.textColor = color
    }

    // MARK: - Actions

    @objc private func handleTabTap(_ sender: UIButton) {
        guard let section = StoreSection(rawValue: sender.tag), section != activeSection else { return }
        SoundEngine.shared.play(.coin)
        selectSection(section)
    }

    @objc private func handleCoinBuy(_ sender: UIButton) {
        coinBuyMap[sender]?()
    }

    @objc private func handleWatchAd(_ sender: UIButton) {
        guard let reward = adRewardMap[sender] else { return }
        SoundEngine.shared.play(.coin)
        showStatus("LOADING REWARDED AD...", color: .cyan)

        RewardedAdManager.shared.presentRewardedAd(from: self, reward: reward) { [weak self] result in
            guard let self else { return }
            switch result {
            case .rewarded(let message):
                SoundEngine.shared.play(.levelComplete)
                self.showStatus(message, color: RetroScanlineFont.neonGreen)
                self.renderActiveSection()
            case .dismissedEarly:
                SoundEngine.shared.play(.hurt)
                self.showStatus("AD SKIPPED — NO REWARD GRANTED", color: .orange)
            case .dailyLimitReached(let limit):
                SoundEngine.shared.play(.hurt)
                self.showStatus("DAILY AD LIMIT REACHED (\(limit)/DAY)", color: .orange)
            case .failed(let message):
                SoundEngine.shared.play(.hurt)
                self.showStatus(message, color: .orange)
            }
        }
    }

    @objc private func handleIAPBuy(_ sender: UIButton) {
        guard let productID = iapBuyMap[sender] else { return }
        SoundEngine.shared.play(.coin)
        showStatus("CONTACTING APP STORE...", color: .cyan)

        Task { @MainActor [weak self] in
            let result = await StoreKitManager.shared.purchase(productID: productID)
            guard let self else { return }
            switch result {
            case .purchased(let message):
                SoundEngine.shared.play(.levelComplete)
                self.showStatus(message, color: RetroScanlineFont.neonGreen)
            case .pending:
                self.showStatus("PURCHASE PENDING APPROVAL", color: .yellow)
            case .cancelled:
                self.showStatus("PURCHASE CANCELLED", color: UIColor(white: 0.78, alpha: 1.0))
            case .unavailable(let message), .failed(let message):
                SoundEngine.shared.play(.hurt)
                self.showStatus(message, color: .orange)
            }
        }
    }

    @objc private func handleRestore() {
        SoundEngine.shared.play(.coin)
        showStatus("RESTORING PURCHASES...", color: .cyan)

        Task { @MainActor [weak self] in
            let restored = await StoreKitManager.shared.restorePurchases()
            guard let self else { return }
            if restored > 0 {
                SoundEngine.shared.play(.levelComplete)
                self.showStatus("RESTORED \(restored) BADGE\(restored == 1 ? "" : "S")!", color: RetroScanlineFont.neonGreen)
            } else {
                self.showStatus("ALL PURCHASES UP TO DATE", color: RetroScanlineFont.neonGreen)
            }
        }
    }

    @objc private func handleBack() {
        SoundEngine.shared.play(.coin)
        let oldFrame = view.frame
        let newFrame = CGRect(x: oldFrame.origin.x, y: -oldFrame.height, width: oldFrame.width, height: oldFrame.height)
        UIView.animate(withDuration: 0.45, animations: {
            self.view.frame = newFrame
        }) { finished in
            if finished {
                self.view.removeFromSuperview()
                for controller in self.parent?.children ?? [] {
                    if controller is GameStateMenuVC || controller is InterruptGameMenuVC {
                        controller.view.isUserInteractionEnabled = true
                    }
                }
                self.removeFromParent()
            }
        }
    }
}
