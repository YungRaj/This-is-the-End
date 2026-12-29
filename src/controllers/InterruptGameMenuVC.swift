//
//  InterruptGameMenuVC.swift
//  This is the End
//

import AccessibilityID
import UIKit

/// Display modes supported by ``InterruptGameMenuVC``.
enum InterruptedGameMode: Int {
    /// Pause menu (`Play`, `Save and Quit`, `Quit`, `Store`).
    case paused
    /// Game over menu (`Retry`, `Quit`, `Store`).
    case gameOver
    /// Item pickup overlay (reserved).
    case retrievedItem
    /// Level completion overlay (reserved).
    case levelCompleted
    /// World completion overlay (reserved).
    case worldCompleted
}

/// Modal overlay view controller displayed over ``GameInstanceVC`` when gameplay is paused or ends.
class InterruptGameMenuVC: UIViewController {
    private let mode: InterruptedGameMode
    private var tapGesture: UITapGestureRecognizer?
    private var interruptView: UIView?
    private var continueGame: UIButton?
    private var replayLevel: UIButton?
    private var saveAndQuit: UIButton?
    private var quit: UIButton?
    private var store: UIButton?
    private var loadoutButtons: [UIButton] = []

    /// Initializes the overlay configured for `mode`.
    /// - Parameter mode: Whether to show the pause, game-over, or completion menu.
    init(type mode: InterruptedGameMode) {
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
        setUpTapGesture()
    }

    required init?(coder: NSCoder) {
        self.mode = .paused
        super.init(coder: coder)
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpInterruptGame()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refreshLoadoutCounts),
            name: .storeWalletDidChange,
            object: nil
        )

        switch mode {
        case .gameOver:
            setUpGameOverMenu()
        case .paused:
            setUpPauseMenu()
        case .levelCompleted, .worldCompleted:
            setUpCompletionMenu()
        case .retrievedItem:
            break
        }
    }

    /// Builds the dimmed backdrop, striped border container, and mode title graphic.
    private func setUpInterruptGame() {
        let container = UIView()
        view.isUserInteractionEnabled = true
        view.backgroundColor = UIColor(red: 0, green: 0, blue: 0, alpha: 0.5)
        container.backgroundColor = UIColor(white: 0.5, alpha: 1.0)

        let center = CGPoint(x: view.frame.width / 2, y: view.frame.height / 2)
        let width = view.frame.width / 1.5
        let height = view.frame.height / 1.2
        let frame = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        container.frame = frame

        let borderImg = Bundle.main.path(forResource: "heightborder", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        let line1 = CALayer()
        line1.contents = borderImg
        line1.frame = CGRect(x: 0, y: 0, width: frame.width, height: frame.height / 15)

        let line2 = CALayer()
        line2.anchorPoint = .zero
        line2.contents = borderImg
        line2.frame = CGRect(x: frame.width, y: 0, width: frame.height, height: frame.height / 15)
        line2.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)

        let line3 = CALayer()
        line3.anchorPoint = .zero
        line3.contents = borderImg
        line3.frame = CGRect(x: frame.width, y: frame.height, width: frame.width, height: frame.height / 15)
        line3.transform = CATransform3DMakeRotation(.pi, 0, 0, 1)

        let line4 = CALayer()
        line4.anchorPoint = .zero
        line4.contents = borderImg
        line4.frame = CGRect(x: 0, y: frame.height, width: frame.height, height: frame.height / 15)
        line4.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

        container.layer.addSublayer(line2)
        container.layer.addSublayer(line3)
        container.layer.addSublayer(line4)
        container.layer.addSublayer(line1)

        view.addSubview(container)

        let interruption = CALayer()
        switch mode {
        case .gameOver:
            interruption.contents = Bundle.main.path(forResource: "gameover", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            interruption.frame = CGRect(x: frame.width / 4, y: frame.height / 5, width: frame.width / 2, height: frame.height / 4)
        case .paused:
            interruption.contents = Bundle.main.path(forResource: "paused", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            interruption.frame = CGRect(x: frame.width / 3, y: frame.height / 4, width: frame.width / 3, height: frame.height / 6)
        case .levelCompleted:
            let headerH = max(24, frame.height * 0.19)
            let titleView = RetroScanlineFont.imageView("LEVEL COMPLETE", height: headerH, color: RetroScanlineFont.neonGreen)
            titleView.frame = CGRect(x: frame.width * 0.08, y: frame.height * 0.22, width: frame.width * 0.84, height: frame.height * 0.22)
            container.addSubview(titleView)
        case .worldCompleted:
            let headerH = max(24, frame.height * 0.19)
            let titleView = RetroScanlineFont.imageView("WORLD COMPLETE", height: headerH, color: RetroScanlineFont.neonGreen)
            titleView.frame = CGRect(x: frame.width * 0.08, y: frame.height * 0.22, width: frame.width * 0.84, height: frame.height * 0.22)
            container.addSubview(titleView)
        default:
            break
        }
        container.layer.addSublayer(interruption)
        interruptView = container
    }

    /// Lays out Next Level, Replay, and Quit buttons for `.levelCompleted` and `.worldCompleted` modes.
    private func setUpCompletionMenu() {
        guard let interruptView else { return }
        if continueGame == nil { continueGame = UIButton(type: .custom) }
        if replayLevel == nil { replayLevel = UIButton(type: .custom) }
        if quit == nil { quit = UIButton(type: .custom) }

        let frame = interruptView.frame
        let buttonImg = Bundle.main.path(forResource: "button", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
        let btnY = frame.height / 1.8
        let btnH = frame.height / 6
        let totalW = frame.width * 0.84
        let gap = frame.width * 0.025
        let nextW = totalW * 0.40
        let replayW = totalW * 0.32
        let quitW = totalW - nextW - replayW - gap * 2
        let startX = (frame.width - totalW) * 0.5

        if let continueGame {
            continueGame.setBackgroundImage(buttonImg, for: .normal)
            continueGame.frame = CGRect(x: startX, y: btnY, width: nextW, height: btnH)
            interruptView.addSubview(continueGame)

            let bf = continueGame.frame
            let nextView = RetroScanlineFont.imageView("NEXT LEVEL", height: max(14, bf.height * 0.48), color: RetroScanlineFont.neonGreen, scanlines: 9)
            nextView.frame = CGRect(x: bf.width * 0.07, y: bf.height * 0.24, width: bf.width * 0.86, height: bf.height * 0.52)
            nextView.isUserInteractionEnabled = false
            continueGame.addSubview(nextView)
        }

        if let replayLevel {
            replayLevel.setBackgroundImage(buttonImg, for: .normal)
            replayLevel.frame = CGRect(x: startX + nextW + gap, y: btnY, width: replayW, height: btnH)
            interruptView.addSubview(replayLevel)

            let rf = replayLevel.frame
            let replayView = RetroScanlineFont.imageView("REPLAY", height: max(14, rf.height * 0.48), color: RetroScanlineFont.neonGreen, scanlines: 9)
            replayView.frame = CGRect(x: rf.width * 0.10, y: rf.height * 0.24, width: rf.width * 0.80, height: rf.height * 0.52)
            replayView.isUserInteractionEnabled = false
            replayLevel.addSubview(replayView)
        }

        if let quit {
            quit.setBackgroundImage(buttonImg, for: .normal)
            quit.frame = CGRect(x: startX + nextW + replayW + gap * 2, y: btnY, width: quitW, height: btnH)
            interruptView.addSubview(quit)

            let qf = quit.frame
            let quitText = CALayer()
            quitText.contents = Bundle.main.path(forResource: "quit", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            quitText.frame = CGRect(x: qf.width / 6, y: qf.height / 4, width: qf.width / 1.5, height: qf.height / 2)
            quit.layer.addSublayer(quitText)
        }
    }

    /// Lays out the Retry, Quit, and Store buttons for `.gameOver` mode.
    private func setUpGameOverMenu() {
        guard let interruptView else { return }
        if continueGame == nil { continueGame = UIButton(type: .custom) }
        if quit == nil { quit = UIButton(type: .custom) }
        if store == nil { store = UIButton(type: .custom) }

        let frame = interruptView.frame
        let buttonImg = Bundle.main.path(forResource: "button", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
        let squareImg = Bundle.main.path(forResource: "squarebutton", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }

        if let continueGame {
            continueGame.setBackgroundImage(buttonImg, for: .normal)
            continueGame.frame = CGRect(x: frame.width / 6, y: frame.height / 1.8, width: frame.width / 5, height: frame.height / 6)
            interruptView.addSubview(continueGame)

            let bf = continueGame.frame
            let retryText = CALayer()
            retryText.contents = Bundle.main.path(forResource: "retry", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            retryText.frame = CGRect(x: bf.width / 8, y: bf.height / 3.5, width: bf.width / 2, height: bf.height / 2.4)
            continueGame.layer.addSublayer(retryText)

            let retrySymbol = CALayer()
            retrySymbol.contents = Bundle.main.path(forResource: "retrysymbol", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            retrySymbol.frame = CGRect(x: bf.width * 0.7, y: bf.height / 3, width: bf.width / 6, height: bf.height / 3)
            continueGame.layer.addSublayer(retrySymbol)
        }

        if let quit {
            quit.setBackgroundImage(buttonImg, for: .normal)
            quit.frame = CGRect(
                x: frame.width / 6 + frame.width / 5 + frame.width / 12,
                y: frame.height / 1.8,
                width: frame.width / 5,
                height: frame.height / 6
            )
            interruptView.addSubview(quit)

            let quitText = CALayer()
            quitText.contents = Bundle.main.path(forResource: "quit", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            quitText.frame = CGRect(x: quit.frame.width / 6, y: quit.frame.height / 4, width: quit.frame.width / 1.5, height: quit.frame.height / 2)
            quit.layer.addSublayer(quitText)
        }

        if let store {
            store.frame = CGRect(
                x: frame.width / 6 + frame.width * 2 / 5 + frame.width / 12 + frame.width / 12,
                y: frame.height / 1.8,
                width: frame.width / 8,
                height: frame.height / 6
            )
            store.setBackgroundImage(squareImg, for: .normal)
            store.accessibilityIdentifier = AccessibilityID.InterruptMenu.storeButton
            interruptView.addSubview(store)

            let sf = store.frame
            let storeIcon = CALayer()
            storeIcon.contents = Bundle.main.path(forResource: "shopsymbol", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            storeIcon.frame = CGRect(x: sf.width / 4, y: sf.height / 4, width: sf.width / 1.8, height: sf.height / 2.25)
            store.layer.addSublayer(storeIcon)
        }
    }

    /// Lays out the Play (Resume), Save and Quit, Quit, and Store buttons for `.paused` mode.
    private func setUpPauseMenu() {
        guard let interruptView else { return }
        if continueGame == nil { continueGame = UIButton(type: .custom) }
        if saveAndQuit == nil { saveAndQuit = UIButton(type: .custom) }
        if quit == nil { quit = UIButton(type: .custom) }
        if store == nil { store = UIButton(type: .custom) }

        let frame = interruptView.frame
        let buttonImg = Bundle.main.path(forResource: "button", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
        let squareImg = Bundle.main.path(forResource: "squarebutton", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }

        var continueFrame = CGRect.zero
        if let continueGame {
            continueGame.setBackgroundImage(buttonImg, for: .normal)
            continueGame.frame = CGRect(x: frame.width / 12, y: frame.height / 2, width: frame.width / 5, height: frame.height / 6)
            interruptView.addSubview(continueGame)
            continueFrame = continueGame.frame

            let playText = CALayer()
            playText.contents = Bundle.main.path(forResource: "play", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            playText.frame = CGRect(x: continueFrame.width / 6, y: continueFrame.height / 3.5, width: continueFrame.width / 2, height: continueFrame.height / 2.5)
            continueGame.layer.addSublayer(playText)

            let playSymbol = CALayer()
            playSymbol.contents = Bundle.main.path(forResource: "playsymbol", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            playSymbol.frame = CGRect(x: continueFrame.width * 0.7, y: continueFrame.height / 3, width: continueFrame.width / 4, height: continueFrame.height / 3)
            continueGame.layer.addSublayer(playSymbol)
        }

        var saveFrame = CGRect.zero
        if let saveAndQuit {
            saveAndQuit.frame = CGRect(x: frame.width * 3.5 / 10, y: frame.height / 2, width: frame.width / 3.34, height: frame.height / 6)
            saveAndQuit.setBackgroundImage(buttonImg, for: .normal)
            interruptView.addSubview(saveAndQuit)
            saveFrame = saveAndQuit.frame

            let saveText = CALayer()
            saveText.contents = Bundle.main.path(forResource: "saveandquit", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            saveText.frame = CGRect(x: saveFrame.width / 12, y: saveFrame.height / 4, width: saveFrame.width / 1.2, height: saveFrame.height / 2.2)
            saveAndQuit.layer.addSublayer(saveText)
        }

        if let quit {
            let quitX = saveFrame.origin.x + saveFrame.width + (saveFrame.origin.x - (continueFrame.origin.x + continueFrame.width))
            quit.frame = CGRect(x: quitX, y: frame.height / 2, width: frame.width / 5, height: frame.height / 6)
            quit.setBackgroundImage(buttonImg, for: .normal)
            interruptView.addSubview(quit)

            let qf = quit.frame
            let quitText = CALayer()
            quitText.contents = Bundle.main.path(forResource: "quit", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            quitText.frame = CGRect(x: qf.width / 6, y: qf.height / 4, width: qf.width / 1.5, height: qf.height / 2)
            quit.layer.addSublayer(quitText)
        }

        if let store {
            store.frame = CGRect(
                x: frame.width * 0.79,
                y: frame.height / 1.25 - frame.height / 12,
                width: frame.width / 8,
                height: frame.height / 6
            )
            store.setBackgroundImage(squareImg, for: .normal)
            store.accessibilityIdentifier = AccessibilityID.InterruptMenu.storeButton
            interruptView.addSubview(store)

            let sf = store.frame
            let storeIcon = CALayer()
            storeIcon.contents = Bundle.main.path(forResource: "shopsymbol", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            storeIcon.frame = CGRect(x: sf.width / 4, y: sf.height / 4, width: sf.width / 1.8, height: sf.height / 2.25)
            store.layer.addSublayer(storeIcon)
        }

        // Compact Loadout bar at bottom-left of Pause panel to pop owned StoreWallet power-ups mid-stage.
        loadoutButtons.forEach { $0.removeFromSuperview() }
        loadoutButtons = []
        let types = PowerUpType.allCases
        let barW = frame.width * 0.67
        let barGap: CGFloat = 6
        let btnW = (barW - barGap * CGFloat(types.count - 1)) / CGFloat(types.count)
        let btnH = frame.height / 6
        let barX = frame.width / 12
        let barY = frame.height / 1.25 - frame.height / 12

        for (idx, type) in types.enumerated() {
            let count = StoreWallet.shared.powerUpCount(for: type)
            let btn = UIButton(type: .custom)
            btn.tag = type.rawValue
            btn.frame = CGRect(x: barX + CGFloat(idx) * (btnW + barGap), y: barY, width: btnW, height: btnH)
            btn.backgroundColor = UIColor(red: 0.12, green: 0.14, blue: 0.18, alpha: 0.95)
            btn.layer.borderWidth = 1.5
            btn.layer.borderColor = (count > 0 ? UIColor.cyan : UIColor.darkGray).cgColor
            btn.alpha = count > 0 ? 1.0 : 0.45

            let icon = UIImageView(image: UIImage(named: "\(type.assetName)1.png"))
            icon.contentMode = .scaleAspectFit
            icon.layer.magnificationFilter = .nearest
            icon.frame = CGRect(x: 4, y: btnH * 0.16, width: btnH * 0.68, height: btnH * 0.68)
            icon.isUserInteractionEnabled = false
            btn.addSubview(icon)

            let lbl = UILabel(frame: CGRect(x: icon.frame.maxX + 2, y: 0, width: btnW - icon.frame.maxX - 4, height: btnH))
            lbl.text = "x\(count)"
            lbl.font = UIFont(name: "Courier-Bold", size: max(10, btnH * 0.40))
            lbl.textColor = count > 0 ? .yellow : .lightGray
            lbl.textAlignment = .center
            lbl.isUserInteractionEnabled = false
            btn.addSubview(lbl)

            interruptView.addSubview(btn)
            loadoutButtons.append(btn)
        }
    }

    private func cleanUpPauseMenu() {
        interruptView?.removeFromSuperview()
        continueGame?.removeFromSuperview()
        replayLevel?.removeFromSuperview()
        saveAndQuit?.removeFromSuperview()
        quit?.removeFromSuperview()
        store?.removeFromSuperview()

        interruptView = nil
        continueGame = nil
        replayLevel = nil
        saveAndQuit = nil
        quit = nil
        store = nil
    }

    /// Dispatches taps on Resume, Save and Quit, Retry, or Quit depending on ``mode``.
    @objc private func tapView(_ gesture: UITapGestureRecognizer) {
        guard let interruptView else { return }
        let point = gesture.location(in: interruptView)

        if mode == .paused {
            if let continueGame, continueGame.frame.contains(point) {
                let transition = CATransition()
                transition.duration = 0.5
                transition.type = .fade
                view.window?.layer.add(transition, forKey: nil)

                view.removeFromSuperview()
                removeFromParent()

                NotificationCenter.default.post(name: .gameResume, object: nil)
            } else if let saveAndQuit, saveAndQuit.frame.contains(point) {
                NotificationCenter.default.post(name: .gameSave, object: nil)
                InterstitialAdManager.shared.maybePresentInterstitial(from: parent) { [weak self] in
                    self?.loadGameMenu()
                }
            } else if let quit, quit.frame.contains(point) {
                InterstitialAdManager.shared.maybePresentInterstitial(from: parent) { [weak self] in
                    self?.loadGameMenu()
                }
            } else if let store, store.frame.contains(point) {
                openStoreOverlay()
            } else if let tapped = loadoutButtons.first(where: { $0.frame.contains(point) }),
                      let type = PowerUpType(rawValue: tapped.tag),
                      StoreWallet.shared.consumePowerUp(type) {
                NotificationCenter.default.post(name: .useStoredPowerUp, object: type.rawValue)
                let transition = CATransition()
                transition.duration = 0.35
                transition.type = .fade
                view.window?.layer.add(transition, forKey: nil)
                view.removeFromSuperview()
                removeFromParent()
                NotificationCenter.default.post(name: .gameResume, object: nil)
            }
        } else if mode == .gameOver || mode == .levelCompleted || mode == .worldCompleted {
            if let continueGame, continueGame.frame.contains(point), let parentVC = parent {
                let isNextLevelTransition = (mode == .levelCompleted || mode == .worldCompleted)
                let proceed = { [weak self, weak parentVC] in
                    guard let self, let parentVC else { return }
                    if self.mode == .worldCompleted,
                       let titeVC = parentVC as? TITEViewController,
                       let data = titeVC.gameDataSelected,
                       data.worlds >= GameLevel.finalWorld {
                        // Campaign complete: save at the final world's start and return to the save slots.
                        data.levels = 1
                        data.save(toState: data.state)
                        self.loadGameMenu()
                        return
                    }
                    if let titeVC = parentVC as? TITEViewController, let data = titeVC.gameDataSelected {
                        if self.mode == .levelCompleted {
                            data.levels += 1
                        } else if self.mode == .worldCompleted {
                            data.worlds = min(Int32(GameLevel.finalWorld), data.worlds + 1)
                            data.levels = 1
                        } else if self.mode == .gameOver {
                            data.health = 100
                            data.lives = max(3, data.lives)
                        }
                        data.save(toState: data.state)
                    }

                    let gameInstance = GameInstanceVC()
                    parentVC.addChild(gameInstance)
                    parentVC.view.addSubview(gameInstance.view)

                    let transition = CATransition()
                    transition.duration = 0.5
                    transition.type = .fade
                    self.view.window?.layer.add(transition, forKey: nil)

                    let oldChildren = Array(parentVC.children.prefix(2))
                    for child in oldChildren {
                        child.view.removeFromSuperview()
                        child.removeFromParent()
                    }
                }
                if isNextLevelTransition {
                    InterstitialAdManager.shared.maybePresentInterstitial(from: parentVC, onContinue: proceed)
                } else {
                    proceed()
                }
            } else if let replayLevel, replayLevel.frame.contains(point), let parentVC = parent {
                // Roll back score, coins, lives, health, kills, shots, pickups, and wallet coins
                // to the pre-level snapshot so replaying a completed level cannot be exploited to farm.
                if let titeVC = parentVC as? TITEViewController, let data = titeVC.gameDataSelected {
                    data.restoreLevelStartSnapshot()
                    data.save(toState: data.state)
                }
                let gameInstance = GameInstanceVC()
                parentVC.addChild(gameInstance)
                parentVC.view.addSubview(gameInstance.view)

                let transition = CATransition()
                transition.duration = 0.5
                transition.type = .fade
                view.window?.layer.add(transition, forKey: nil)

                let oldChildren = Array(parentVC.children.prefix(2))
                for child in oldChildren {
                    child.view.removeFromSuperview()
                    child.removeFromParent()
                }
            } else if let quit, quit.frame.contains(point) {
                InterstitialAdManager.shared.maybePresentInterstitial(from: parent) { [weak self] in
                    self?.loadGameMenu()
                }
            } else if mode == .gameOver, let store, store.frame.contains(point) {
                openStoreOverlay()
            }
        }
    }

    /// Presents ``StoreViewController`` over the Pause / Game Over overlay so players can
    /// buy gear or watch a rewarded ad mid-run and immediately return to the Pause Loadout bar.
    private func openStoreOverlay() {
        guard let parentVC = parent else { return }
        SoundEngine.shared.play(.coin)
        let storeVC = StoreViewController()
        parentVC.addChild(storeVC)
        parentVC.view.addSubview(storeVC.view)
        storeVC.didMove(toParent: parentVC)

        let transition = CATransition()
        transition.duration = 0.45
        transition.type = .push
        transition.subtype = .fromBottom
        storeVC.view.layer.add(transition, forKey: nil)

        view.isUserInteractionEnabled = false
    }

    /// Updates the Pause Loadout bar counts live when ``StoreWallet`` changes inside the Store overlay.
    @objc private func refreshLoadoutCounts() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            for btn in self.loadoutButtons {
                guard let type = PowerUpType(rawValue: btn.tag) else { continue }
                let count = StoreWallet.shared.powerUpCount(for: type)
                btn.layer.borderColor = (count > 0 ? UIColor.cyan : UIColor.darkGray).cgColor
                btn.alpha = count > 0 ? 1.0 : 0.45
                if let lbl = btn.subviews.first(where: { $0 is UILabel }) as? UILabel {
                    lbl.text = "x\(count)"
                    lbl.textColor = count > 0 ? .yellow : .lightGray
                }
            }
        }
    }

    /// Tears down gameplay and this overlay, clears the active save selection, and returns to ``GameStateMenuVC``.
    private func loadGameMenu() {
        guard let parentVC = parent else { return }

        if let titeVC = parentVC as? TITEViewController {
            titeVC.gameDataSelected = nil
        }

        let gameStateMenu = GameStateMenuVC()
        let transition = CATransition()
        transition.duration = 0.5
        transition.type = .fade

        let oldGameInstance = parentVC.children.first

        parentVC.addChild(gameStateMenu)
        parentVC.view.addSubview(gameStateMenu.view)
        parentVC.view.layer.add(transition, forKey: nil)

        oldGameInstance?.view.removeFromSuperview()
        oldGameInstance?.removeFromParent()

        view.removeFromSuperview()
        removeFromParent()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        cleanUpPauseMenu()
    }
}
