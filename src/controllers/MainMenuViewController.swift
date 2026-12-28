//
//  MainMenuViewController.swift
//  This is the End
//

import AccessibilityID
import GameKit
import UIKit

/// Animated title screen view controller presenting Play, Help, and Settings actions
/// and initiating Game Center local-player authentication.
class MainMenuViewController: UIViewController {
    private var updateFrameTimer: Timer?
    private var tapGesture: UITapGestureRecognizer?
    private var playButton: UIButton?
    private var playText: CALayer?
    private var helpButton: UIButton?
    private var helpText: CALayer?
    private var settingsButton: UIButton?
    private var settingsText: CALayer?

    private static var frameCount = 0

    private var imageView: UIImageView {
        view as! UIImageView
    }

    override func loadView() {
        let iv = UIImageView(frame: UIScreen.main.bounds)
        iv.isUserInteractionEnabled = true
        view = iv
    }

    override func viewDidLoad() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pauseUpdateFrame(_:)),
            name: .mainMenuPauseFrame,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playUpdateFrame(_:)),
            name: .mainMenuResumeFrame,
            object: nil
        )

        super.viewDidLoad()

        setUpTapGesture()
        setUpPlayer()
        setUpView()
        authenticateLocalPlayer()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        if updateFrameTimer == nil {
            updateFrameTimer = Timer.scheduledTimer(
                timeInterval: 2.5 / 11.0,
                target: self,
                selector: #selector(updateFrame(_:)),
                userInfo: nil,
                repeats: true
            )
        }

        if ProcessInfo.processInfo.arguments.contains("--record-demo") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self, let rootVC = self.parent as? TITEViewController else { return }
                let data = GameData()
                data.reset()
                let args = ProcessInfo.processInfo.arguments
                if let i = args.firstIndex(of: "--demo-level"), i + 1 < args.count {
                    let parts = args[i + 1].split(separator: "-").compactMap { Int32($0) }
                    data.worlds = parts.first ?? 1
                    data.levels = parts.count > 1 ? parts[1] : 1
                } else {
                    data.worlds = 1
                    data.levels = 1
                }
                rootVC.gameDataSelected = data
                let gameVC = GameInstanceVC()
                rootVC.addChild(gameVC)
                rootVC.view.addSubview(gameVC.view)
                self.view.removeFromSuperview()
                self.removeFromParent()
            }
        }
    }

    /// Authenticates `GKLocalPlayer.local` with Game Center and updates ``TITEViewController/gameCenterEnabled``.
    private func authenticateLocalPlayer() {
        let localPlayer = GKLocalPlayer.local
        let rootVC = parent as? TITEViewController

        localPlayer.authenticateHandler = { [weak self, weak rootVC] viewController, _ in
            if let viewController {
                self?.present(viewController, animated: true)
            } else if GKLocalPlayer.local.isAuthenticated {
                rootVC?.gameCenterEnabled = true
                GKLocalPlayer.local.loadDefaultLeaderboardIdentifier { _, error in
                    if let error {
                        NSLog("%@", error.localizedDescription)
                    }
                }
            } else {
                rootVC?.gameCenterEnabled = false
            }
        }
    }

    /// Advances the 11-frame title screen animation (`mm1.png`–`mm11.png`) and returns the next frame.
    private func imageWithFrameCount() -> UIImage? {
        if Self.frameCount >= 11 {
            Self.frameCount = 0
        }
        Self.frameCount += 1
        return Bundle.main.path(forResource: "mm\(Self.frameCount)", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0) }
    }

    @objc private func updateFrame(_ timer: Timer) {
        imageView.image = imageWithFrameCount()
    }

    private func setUpView() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            setUpPadView()
        } else {
            setUpPhoneView()
        }
    }

    private func setUpPadView() {
        setUpPhoneView()
    }

    private func setUpPhoneView() {
        imageView.image = imageWithFrameCount()
        updateFrameTimer = Timer.scheduledTimer(
            timeInterval: 2.5 / 11.0,
            target: self,
            selector: #selector(updateFrame(_:)),
            userInfo: nil,
            repeats: true
        )

        let playImg = Bundle.main.path(forResource: "playbutton", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
        let optionsImg = UIImage(named: "button.png")

        let playTextImg = Bundle.main.path(forResource: "play", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
        let helpTextImg = Bundle.main.path(forResource: "help", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
        let settingsTextImg = Bundle.main.path(forResource: "settings", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        let playBtn = UIButton(type: .custom)
        let helpBtn = UIButton(type: .custom)
        let settingsBtn = UIButton(type: .custom)

        playBtn.accessibilityIdentifier = AccessibilityID.MainMenu.playButton
        helpBtn.accessibilityIdentifier = AccessibilityID.MainMenu.helpButton
        settingsBtn.accessibilityIdentifier = AccessibilityID.MainMenu.settingsButton

        let pText = CALayer()
        let hText = CALayer()
        let sText = CALayer()

        playBtn.setImage(playImg, for: .normal)
        helpBtn.setImage(optionsImg, for: .normal)
        settingsBtn.setImage(optionsImg, for: .normal)

        pText.contents = playTextImg
        hText.contents = helpTextImg
        sText.contents = settingsTextImg

        let screen = UIScreen.main.bounds

        playBtn.frame = CGRect(x: screen.width / 5, y: screen.height / 1.4, width: screen.width / 6, height: screen.height / 5)
        pText.frame = CGRect(x: playBtn.frame.width / 12, y: playBtn.frame.height / 2.5, width: playBtn.frame.width / 1.2, height: playBtn.frame.height / 2.5)

        helpBtn.frame = CGRect(x: screen.width / 2.25, y: screen.height / 1.3, width: screen.width / 6, height: screen.height / 8)
        hText.frame = CGRect(x: helpBtn.frame.width / 8, y: helpBtn.frame.height / 4.5, width: helpBtn.frame.width / 1.3, height: helpBtn.frame.height / 1.85)

        settingsBtn.frame = CGRect(x: screen.width / 1.45, y: screen.height / 1.3, width: screen.width / 6, height: screen.height / 8)
        sText.frame = CGRect(x: settingsBtn.frame.width / 12, y: settingsBtn.frame.height / 4, width: settingsBtn.frame.width / 1.2, height: settingsBtn.frame.height / 1.9)

        view.addSubview(playBtn)
        view.addSubview(helpBtn)
        view.addSubview(settingsBtn)

        playBtn.layer.addSublayer(pText)
        helpBtn.layer.addSublayer(hText)
        settingsBtn.layer.addSublayer(sText)

        playButton = playBtn
        helpButton = helpBtn
        settingsButton = settingsBtn
        playText = pText
        helpText = hText
        settingsText = sText
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    private func setUpPlayer() {
        _ = Player.loadPlayerInstance()
    }

    private func cleanUpMainMenuItems() {
        invalidateUpdateFrameTimer()
        playButton?.removeFromSuperview()
        settingsButton?.removeFromSuperview()
        helpButton?.removeFromSuperview()
        playText?.removeFromSuperlayer()
        helpText?.removeFromSuperlayer()
        settingsText?.removeFromSuperlayer()

        playButton = nil
        helpButton = nil
        settingsButton = nil
        playText = nil
        helpText = nil
        settingsText = nil
    }

    @objc private func pauseUpdateFrame(_ notification: Notification) {
        if notification.name == .mainMenuPauseFrame {
            invalidateUpdateFrameTimer()
        }
    }

    @objc private func playUpdateFrame(_ notification: Notification) {
        if notification.name == .mainMenuResumeFrame {
            invalidateUpdateFrameTimer()
            updateFrameTimer = Timer.scheduledTimer(
                timeInterval: 2.5 / 11.0,
                target: self,
                selector: #selector(updateFrame(_:)),
                userInfo: nil,
                repeats: true
            )
        }

    }

    private func invalidateUpdateFrameTimer() {
        updateFrameTimer?.invalidate()
        updateFrameTimer = nil
    }

    /// Handles taps on Play, Help, and Settings and transitions to the corresponding child controller.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)
        guard let parentVC = parent else { return }

        if let playButton, playButton.frame.contains(point) {
            invalidateUpdateFrameTimer()
            let gameStateMenuVC = GameStateMenuVC()

            view.removeFromSuperview()
            removeFromParent()

            parentVC.addChild(gameStateMenuVC)
            parentVC.view.addSubview(gameStateMenuVC.view)
            gameStateMenuVC.didMove(toParent: parentVC)

            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromRight
            parentVC.view.layer.add(transition, forKey: nil)
        } else if let helpButton, helpButton.frame.contains(point) {
            invalidateUpdateFrameTimer()
            let helpMenuVC = HelpMenuVC()

            view.removeFromSuperview()
            parentVC.addChild(helpMenuVC)
            parentVC.view.addSubview(helpMenuVC.view)
            helpMenuVC.didMove(toParent: parentVC)

            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromTop
            parentVC.view.layer.add(transition, forKey: nil)
        } else if let settingsButton, settingsButton.frame.contains(point) {
            invalidateUpdateFrameTimer()
            let settingsMenuVC = SettingsMenuVC()

            view.removeFromSuperview()
            parentVC.addChild(settingsMenuVC)
            parentVC.view.addSubview(settingsMenuVC.view)
            settingsMenuVC.didMove(toParent: parentVC)

            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromTop
            parentVC.view.layer.add(transition, forKey: nil)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        cleanUpMainMenuItems()
    }
}
