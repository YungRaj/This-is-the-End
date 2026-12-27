//
//  SettingsMenuVC.swift
//  This is the End
//

import UIKit

/// Settings screen view controller providing striped border chrome, persistent Sound FX & Haptics
/// toggles backed by ``PlayerSettings``, and Back navigation to ``MainMenuViewController``.
class SettingsMenuVC: UIViewController {
    private var backButton = UIButton(type: .custom)
    private var soundButton = UIButton(type: .custom)
    private var hapticsButton = UIButton(type: .custom)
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
        view.backgroundColor = UIColor(red: 0.08, green: 0.09, blue: 0.16, alpha: 1.0)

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
        view.addSubview(backButton)

        let btnSize = backButton.frame.size
        let backText = CALayer()
        backText.frame = CGRect(x: btnSize.width / 6, y: btnSize.height / 4, width: btnSize.width / 1.5, height: btnSize.height / 2)
        backText.contents = backImg
        backButton.layer.addSublayer(backText)

        let title = UILabel(frame: CGRect(x: size.width * 0.2, y: size.height * 0.12, width: size.width * 0.6, height: size.height * 0.12))
        title.text = "SETTINGS"
        title.textAlignment = .center
        title.font = UIFont(name: "Courier-Bold", size: max(22, size.height * 0.08))
        title.textColor = .cyan
        view.addSubview(title)

        let toggleW = size.width * 0.48
        let toggleH = size.height * 0.15
        let toggleX = (size.width - toggleW) * 0.5

        configureToggle(soundButton, frame: CGRect(x: toggleX, y: size.height * 0.34, width: toggleW, height: toggleH))
        configureToggle(hapticsButton, frame: CGRect(x: toggleX, y: size.height * 0.56, width: toggleW, height: toggleH))
        view.addSubview(soundButton)
        view.addSubview(hapticsButton)
        refreshToggleTitles()
    }

    private func configureToggle(_ button: UIButton, frame: CGRect) {
        button.frame = frame
        button.backgroundColor = UIColor(red: 0.13, green: 0.16, blue: 0.28, alpha: 1.0)
        button.layer.borderColor = UIColor.cyan.cgColor
        button.layer.borderWidth = 2.0
        button.layer.cornerRadius = 8.0
        button.titleLabel?.font = UIFont(name: "Courier-Bold", size: max(16, frame.height * 0.38))
        button.setTitleColor(.white, for: .normal)
    }

    private func refreshToggleTitles() {
        let settings = PlayerSettings.shared
        soundButton.setTitle("16-BIT SOUND FX:  \(settings.soundEnabled ? "ON" : "OFF")", for: .normal)
        soundButton.layer.borderColor = (settings.soundEnabled ? UIColor.green : UIColor.gray).cgColor
        hapticsButton.setTitle("HAPTIC FEEDBACK:  \(settings.hapticsEnabled ? "ON" : "OFF")", for: .normal)
        hapticsButton.layer.borderColor = (settings.hapticsEnabled ? UIColor.green : UIColor.gray).cgColor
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
