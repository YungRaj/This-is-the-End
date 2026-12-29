//
//  SettingsMenuVC.swift
//  This is the End
//

import AccessibilityID
import UIKit

/// Settings screen view controller providing striped border chrome, persistent Sound FX & Haptics
/// toggles backed by ``PlayerSettings``, and Back navigation to ``MainMenuViewController``.
class SettingsMenuVC: UIViewController {
    private var backButton = UIButton(type: .custom)
    private var soundButton = UIButton(type: .custom)
    private var hapticsButton = UIButton(type: .custom)
    private var difficultyButton = UIButton(type: .custom)
    private var gameCenterButton = UIButton(type: .custom)
    private var soundLabelView = UIImageView()
    private var hapticsLabelView = UIImageView()
    private var difficultyLabelView = UIImageView()
    private var gameCenterLabelView = UIImageView()
    private var tapGesture: UITapGestureRecognizer?
    private var line1 = CALayer()
    private var line2 = CALayer()
    private var line3 = CALayer()
    private var line4 = CALayer()

    init() {
        super.init(nibName: nil, bundle: nil)
        setUpTapGesture()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpView()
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

        let screen = UIScreen.main.bounds
        let size = screen.size
        var frame = CGRect(x: 0, y: 0, width: screen.width, height: screen.height / (screen.width / (55.0 / 2.0)))

        line1.frame = frame
        frame.origin = CGPoint(x: screen.width, y: 0)
        line2.frame = frame
        line2.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)

        frame.origin = CGPoint(x: screen.width, y: screen.height)
        line3.frame = frame
        line3.transform = CATransform3DMakeRotation(.pi, 0, 0, 1)

        frame.origin = CGPoint(x: 0, y: screen.height)
        line4.frame = frame
        line4.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

        view.layer.addSublayer(line2)
        view.layer.addSublayer(line4)
        view.layer.addSublayer(line1)
        view.layer.addSublayer(line3)

        backButton.frame = CGRect(x: size.width / 20, y: size.height / 16, width: size.width / 8, height: size.height / 8)
        backButton.setBackgroundImage(buttonImg, for: .normal)
        backButton.accessibilityIdentifier = AccessibilityID.SettingsMenu.backButton
        view.addSubview(backButton)

        let btnSize = backButton.frame.size
        let backText = CALayer()
        backText.frame = CGRect(x: btnSize.width / 6, y: btnSize.height / 4, width: btnSize.width / 1.5, height: btnSize.height / 2)
        backText.contents = backImg
        backButton.layer.addSublayer(backText)

        let headerH = max(24, size.height * 0.085)
        let titleView = RetroScanlineFont.imageView("SETTINGS", height: headerH, color: RetroScanlineFont.neonGreen)
        titleView.frame = CGRect(
            x: size.width * 0.22,
            y: size.height * 0.09,
            width: size.width * 0.56,
            height: headerH * 1.15
        )
        view.addSubview(titleView)

        let toggleW = size.width * 0.56
        let toggleH = size.height * 0.125
        let toggleX = (size.width - toggleW) * 0.5

        configureToggle(soundButton, labelView: soundLabelView, frame: CGRect(x: toggleX, y: size.height * 0.24, width: toggleW, height: toggleH), buttonImg: buttonImg)
        configureToggle(hapticsButton, labelView: hapticsLabelView, frame: CGRect(x: toggleX, y: size.height * 0.40, width: toggleW, height: toggleH), buttonImg: buttonImg)
        configureToggle(difficultyButton, labelView: difficultyLabelView, frame: CGRect(x: toggleX, y: size.height * 0.56, width: toggleW, height: toggleH), buttonImg: buttonImg)
        configureToggle(gameCenterButton, labelView: gameCenterLabelView, frame: CGRect(x: toggleX, y: size.height * 0.72, width: toggleW, height: toggleH), buttonImg: buttonImg)
        soundButton.accessibilityIdentifier = AccessibilityID.SettingsMenu.soundToggle
        hapticsButton.accessibilityIdentifier = AccessibilityID.SettingsMenu.hapticsToggle
        difficultyButton.accessibilityIdentifier = AccessibilityID.SettingsMenu.difficultyToggle
        gameCenterButton.accessibilityIdentifier = AccessibilityID.SettingsMenu.gameCenterButton
        view.addSubview(soundButton)
        view.addSubview(hapticsButton)
        view.addSubview(difficultyButton)
        view.addSubview(gameCenterButton)
        refreshToggleTitles()
    }

    private func configureToggle(_ button: UIButton, labelView: UIImageView, frame: CGRect, buttonImg: UIImage?) {
        button.frame = frame
        button.setBackgroundImage(buttonImg, for: .normal)
        button.layer.borderWidth = 2.0

        labelView.contentMode = .scaleAspectFit
        labelView.isUserInteractionEnabled = false
        labelView.frame = CGRect(
            x: frame.width * 0.08,
            y: frame.height * 0.24,
            width: frame.width * 0.84,
            height: frame.height * 0.52
        )
        button.addSubview(labelView)
    }

    private func refreshToggleTitles() {
        let settings = PlayerSettings.shared
        let labelH = max(14, soundButton.bounds.height * 0.44)

        let soundColor: UIColor = settings.soundEnabled ? RetroScanlineFont.neonGreen : UIColor(white: 0.65, alpha: 1.0)
        soundLabelView.image = RetroScanlineFont.render(
            "SOUND FX: \(settings.soundEnabled ? "ON" : "OFF")",
            height: labelH,
            color: soundColor
        )
        soundButton.layer.borderColor = soundColor.cgColor
        soundButton.accessibilityValue = settings.soundEnabled ? "ON" : "OFF"

        let hapticsColor: UIColor = settings.hapticsEnabled ? RetroScanlineFont.neonGreen : UIColor(white: 0.65, alpha: 1.0)
        hapticsLabelView.image = RetroScanlineFont.render(
            "HAPTICS: \(settings.hapticsEnabled ? "ON" : "OFF")",
            height: labelH,
            color: hapticsColor
        )
        hapticsButton.layer.borderColor = hapticsColor.cgColor
        hapticsButton.accessibilityValue = settings.hapticsEnabled ? "ON" : "OFF"

        let diffColor: UIColor
        switch settings.difficulty {
        case .normal: diffColor = RetroScanlineFont.neonGreen
        case .veteran: diffColor = .yellow
        case .nightmare: diffColor = .orange
        }
        difficultyLabelView.image = RetroScanlineFont.render(
            "MODE: \(settings.difficulty.displayName)",
            height: labelH,
            color: diffColor
        )
        difficultyButton.layer.borderColor = diffColor.cgColor
        difficultyButton.accessibilityValue = settings.difficulty.displayName

        let gcColor: UIColor = GameCenterManager.shared.isAuthenticated ? .cyan : UIColor(white: 0.72, alpha: 1.0)
        gameCenterLabelView.image = RetroScanlineFont.render("GAME CENTER", height: labelH, color: gcColor)
        gameCenterButton.layer.borderColor = gcColor.cgColor
    }

    private func mainMenuViewController() -> MainMenuViewController? {
        parent?.children.first { $0 is MainMenuViewController } as? MainMenuViewController
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    /// Handles Back navigation and Sound FX / Haptics preference toggles.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)
        if soundButton.frame.contains(point) {
            PlayerSettings.shared.soundEnabled.toggle()
            PlayerSettings.shared.savePlayerSettings()
            refreshToggleTitles()
            if PlayerSettings.shared.soundEnabled {
                SoundEngine.shared.play(.coin)
            }
            return
        }
        if hapticsButton.frame.contains(point) {
            PlayerSettings.shared.hapticsEnabled.toggle()
            PlayerSettings.shared.savePlayerSettings()
            refreshToggleTitles()
            PlayerSettings.shared.triggerHaptic(.medium)
            return
        }
        if difficultyButton.frame.contains(point) {
            PlayerSettings.shared.difficulty = PlayerSettings.shared.difficulty.next()
            PlayerSettings.shared.savePlayerSettings()
            refreshToggleTitles()
            SoundEngine.shared.play(.coin)
            PlayerSettings.shared.triggerHaptic(.light)
            return
        }
        if gameCenterButton.frame.contains(point) {
            SoundEngine.shared.play(.coin)
            if !GameCenterManager.shared.presentDashboard(from: self) {
                let alert = UIAlertController(
                    title: "Game Center",
                    message: "Sign in to Game Center in iOS Settings to view Leaderboards and Achievements.",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                present(alert, animated: true)
            }
            return
        }
        if backButton.frame.contains(point), let parentVC = parent {
            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromBottom

            let mainMenuVC = mainMenuViewController()
            view.removeFromSuperview()
            removeFromParent()

            if let mainMenuView = mainMenuVC?.view {
                parentVC.view.addSubview(mainMenuView)
            }
            parentVC.view.layer.add(transition, forKey: nil)
        }
    }
}
