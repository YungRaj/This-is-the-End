//
//  HelpMenuVC.swift
//  This is the End
//

import UIKit

/// Help screen view controller presenting a retro arcade Field Manual (controls, power-ups,
/// hazards, and boss tips) with striped border chrome and Back navigation to ``MainMenuViewController``.
class HelpMenuVC: UIViewController {
    private var backButton = UIButton(type: .custom)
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

        let title = UILabel(frame: CGRect(x: size.width * 0.2, y: size.height * 0.08, width: size.width * 0.6, height: size.height * 0.12))
        title.text = "FIELD MANUAL"
        title.textAlignment = .center
        title.font = UIFont(name: "Courier-Bold", size: max(20, size.height * 0.075))
        title.textColor = .cyan
        view.addSubview(title)

        let guide = UITextView(frame: CGRect(
            x: size.width * 0.12,
            y: size.height * 0.22,
            width: size.width * 0.76,
            height: size.height * 0.66
        ))
        guide.isEditable = false
        guide.isSelectable = false
        guide.backgroundColor = UIColor(red: 0.12, green: 0.14, blue: 0.24, alpha: 0.92)
        guide.layer.borderColor = UIColor.cyan.cgColor
        guide.layer.borderWidth = 2.0
        guide.layer.cornerRadius = 8.0
        guide.textContainerInset = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        guide.font = UIFont(name: "Courier-Bold", size: max(12, size.height * 0.036))
        guide.textColor = .white
        guide.text = """
        CONTROLS
        • LEFT / RIGHT ARROWS: Run & steer in mid-air
        • JUMP: Leap over gaps, spikes & stomp enemies
        • FIRE: Rapid-fire blaster (shoot wooden crates to shatter them!)

        POWER-UPS (Hit ? Blocks from underneath)
        • ATTACK: Upgrades Storm Six to the 2x-damage Plasma Rifle
        • DEFENSE: Activates a 2-hit Cyan Energy Shield
        • RUN / JUMP: 15s Turbo Speed & Hyper Jump boosts
        • HEALTH: Restores +35 HP immediately

        STAGE MECHANICS
        • GREEN JUMP PADS: Launch to high bonus rooftop routes
        • AMBER BRIDGES: Crumble shortly after you step on them — keep moving!
        • CHECKPOINTS: Activate mid-stage beacons to lock your respawn point
        • COMBOS: Chain kills within 3.5s for up to 5x score multipliers
        • VILLAIN V: Defeat the Level 3 Boss (watch for his Enraged 2-shot salvo at 50% HP!)
        """
        view.addSubview(guide)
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

    /// Returns to ``MainMenuViewController`` when the Back button is tapped.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)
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
