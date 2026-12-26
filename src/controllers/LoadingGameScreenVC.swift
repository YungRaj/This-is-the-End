//
//  LoadingGameScreenVC.swift
//  This is the End
//

import UIKit

/// Animated firing-range loading screen displayed while transitioning from ``GameStateMenuVC`` into ``GameInstanceVC``.
class LoadingGameScreenVC: UIViewController {
    /// Save slot ``GameData`` to forward to ``TITEViewController/gameDataSelected`` once loading begins.
    var state: GameData?

    private var gameIsReady = false
    private var tapGesture: UITapGestureRecognizer?
    private var loadingScreen: UIImageView?
    private var indicator: UIActivityIndicatorView?
    private var cancelButton: UIButton?
    private var cancelText: CALayer?
    private var updateFrameTimer: Timer?
    private var gameReadyCheckTimer: Timer?
    private var pendingGameVC: GameInstanceVC?

    private static var frameCount: Int32 = 0

    init() {
        super.init(nibName: nil, bundle: nil)
        loadingScreen = UIImageView()
        indicator = UIActivityIndicatorView(style: .large)
        cancelButton = UIButton(type: .custom)
        cancelText = CALayer()
        setUpTapGesture()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpLoadingGameScreen()
        view.backgroundColor = .green
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        startLoadingGame()
    }

    private func setUpData() {
        if loadingScreen == nil { loadingScreen = UIImageView() }
        if indicator == nil { indicator = UIActivityIndicatorView(style: .large) }
        if cancelButton == nil { cancelButton = UIButton(type: .custom) }
        if cancelText == nil { cancelText = CALayer() }
        Self.frameCount = 0
    }

    /// Advances the 21-frame firing-range animation (`ls1.png`–`ls21.png`), preferring `ls-iPad<N>` on iPad when present.
    private func imageWithFrameCount() -> UIImage? {
        if Self.frameCount >= 21 {
            Self.frameCount = 0
        }
        Self.frameCount += 1
        let nextFrame = Self.frameCount

        if UIDevice.current.userInterfaceIdiom == .pad,
           let padPath = Bundle.main.path(forResource: "ls-iPad\(nextFrame)", ofType: "png") {
            return UIImage(contentsOfFile: padPath)
        }

        return Bundle.main.path(forResource: "ls\(nextFrame)", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0) }
    }

    @objc private func updateFrame(_ timer: Timer) {
        loadingScreen?.image = imageWithFrameCount()
    }

    private func setUpLoadingGameScreen() {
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
        setUpData()

        if let loadingScreen {
            loadingScreen.frame = view.bounds
            loadingScreen.image = imageWithFrameCount()
            view.addSubview(loadingScreen)
        }

        updateFrameTimer = Timer.scheduledTimer(
            timeInterval: 4.0 / 21.0,
            target: self,
            selector: #selector(updateFrame(_:)),
            userInfo: nil,
            repeats: true
        )

        cancelButton?.setBackgroundImage(UIImage(named: "button.png"), for: .normal)
        cancelText?.contents = Bundle.main.path(forResource: "cancel", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        let size = view.frame.size

        if let indicator {
            indicator.frame = CGRect(x: size.width / 8, y: size.height / 5, width: size.width / 8, height: size.height / 5)
            indicator.color = .green
            view.addSubview(indicator)
            indicator.startAnimating()
        }

        if let cancelButton {
            cancelButton.frame = CGRect(x: size.width / 2.5, y: size.height / 1.18, width: size.width / 6, height: size.height / 8)
            view.addSubview(cancelButton)

            if let cancelText {
                let btnSize = cancelButton.frame.size
                cancelText.frame = CGRect(x: btnSize.width / 8, y: btnSize.height / 4, width: btnSize.width / 1.25, height: btnSize.height / 2)
                cancelButton.layer.addSublayer(cancelText)
            }
        }
    }

    /// Schedules the readiness timer, stores ``state`` on ``TITEViewController``, and prepares ``GameInstanceVC``.
    private func startLoadingGame() {
        gameReadyCheckTimer = Timer.scheduledTimer(
            timeInterval: 5.0,
            target: self,
            selector: #selector(checkIfGameIsReady(_:)),
            userInfo: nil,
            repeats: false
        )

        if let parentVC = parent as? TITEViewController {
            parentVC.gameDataSelected = state
        }

        pendingGameVC = GameInstanceVC()
        gameIsReady = true
    }

    /// Transitions from the loading screen into ``GameInstanceVC`` once ready.
    @objc private func checkIfGameIsReady(_ timer: Timer) {
        if gameIsReady, let game = pendingGameVC, let parentVC = parent {
            timer.invalidate()

            view.removeFromSuperview()
            removeFromParent()

            parentVC.addChild(game)
            parentVC.view.addSubview(game.view)
            game.didMove(toParent: parentVC)

            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .fade
            parentVC.view.layer.add(transition, forKey: nil)

            cleanUpLoadingGameScreen()
            pendingGameVC = nil
        } else if timer.timeInterval == 0.0 {
            timer.invalidate()
            gameReadyCheckTimer = Timer.scheduledTimer(
                timeInterval: 2.0,
                target: self,
                selector: #selector(checkIfGameIsReady(_:)),
                userInfo: nil,
                repeats: true
            )
        }
    }

    private func cleanUpLoadingGameScreen() {
        updateFrameTimer?.invalidate()
        gameReadyCheckTimer?.invalidate()
        indicator?.stopAnimating()
        indicator?.removeFromSuperview()
        cancelButton?.removeFromSuperview()
        cancelText?.removeFromSuperlayer()
        loadingScreen?.stopAnimating()
        loadingScreen?.removeFromSuperview()

        gameReadyCheckTimer = nil
        updateFrameTimer = nil
        loadingScreen = nil
        indicator = nil
        cancelButton = nil
        cancelText = nil
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    /// Cancels loading when the Cancel button is tapped and flips back to ``GameStateMenuVC``.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)

        if let cancelButton, cancelButton.frame.contains(point), let parentVC = parent {
            if let titeVC = parentVC as? TITEViewController {
                titeVC.gameDataSelected = nil
            }
            state = nil

            let gameStateMenuVC = GameStateMenuVC()
            parentVC.addChild(gameStateMenuVC)
            gameStateMenuVC.didMove(toParent: parentVC)

            cleanUpLoadingGameScreen()
            pendingGameVC = nil

            parentVC.transition(
                from: self,
                to: gameStateMenuVC,
                duration: 0.5,
                options: .transitionFlipFromBottom,
                animations: nil
            ) { [weak self] _ in
                self?.view.removeFromSuperview()
                self?.removeFromParent()
            }
        }
    }

    deinit {
        cleanUpLoadingGameScreen()
    }
}
