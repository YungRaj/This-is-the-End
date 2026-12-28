//
//  GameStateMenuVC.swift
//  This is the End
//

import AccessibilityID
import UIKit

/// Save-slot selection screen displaying 5 ``GameStateView`` cards, Back navigation, and Store access.
class GameStateMenuVC: UIViewController {
    private static let numberOfGameStates = 5

    private var tapGesture: UITapGestureRecognizer?
    private var selectGameTitle: CALayer?
    private var backButton: UIButton?
    private var backText: CALayer?
    private var storeButton: UIButton?
    private var gameStateViews: [GameStateView] = []
    private var dataAlertViewSelected: GameData?
    private var line1: CALayer?
    private var line2: CALayer?
    private var line3: CALayer?
    private var line4: CALayer?

    init() {
        super.init(nibName: nil, bundle: nil)
        setUpData()
        setUpTapGesture()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    private func setUpData() {
        if selectGameTitle == nil { selectGameTitle = CALayer() }
        if backButton == nil { backButton = UIButton(type: .custom) }
        if backText == nil { backText = CALayer() }
        if storeButton == nil { storeButton = UIButton(type: .custom) }
        if line1 == nil { line1 = CALayer() }
        if line2 == nil { line2 = CALayer() }
        if line3 == nil { line3 = CALayer() }
        if line4 == nil { line4 = CALayer() }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpView()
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
        setUpData()

        let selectTitleImg = UIImage(named: "selectgame.png")?.cgImage
        let buttonImg = UIImage(named: "button.png")
        let backTextImg = UIImage(named: "back.png")?.cgImage

        view.backgroundColor = UIColor(white: 0.7, alpha: 1.0)
        let size = view.bounds.size

        if let selectGameTitle {
            selectGameTitle.frame = CGRect(x: size.width / 3, y: size.height / 16, width: size.width / 3, height: size.height / 8)
            selectGameTitle.contents = selectTitleImg
            view.layer.addSublayer(selectGameTitle)
        }

        setUpGameStateViews()

        if let backButton {
            backButton.frame = CGRect(x: size.width / 20, y: size.height / 16, width: size.width / 8, height: size.height / 8)
            backButton.setBackgroundImage(buttonImg, for: .normal)
            backButton.accessibilityIdentifier = AccessibilityID.SelectGame.backButton
            view.addSubview(backButton)

            if let backText {
                let btnSize = backButton.frame.size
                backText.frame = CGRect(x: btnSize.width / 6, y: btnSize.height / 4, width: btnSize.width / 1.5, height: btnSize.height / 2)
                backText.contents = backTextImg
                backButton.layer.addSublayer(backText)
            }
        }

        let frame = view.frame
        if let storeButton {
            storeButton.frame = CGRect(
                x: frame.width - (frame.width / 12 + frame.height / 12),
                y: frame.height / 16,
                width: frame.width / 12,
                height: frame.height / 8
            )
            let squareImg = Bundle.main.path(forResource: "squarebutton", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
            storeButton.setBackgroundImage(squareImg, for: .normal)
            storeButton.accessibilityIdentifier = AccessibilityID.SelectGame.storeButton
            view.addSubview(storeButton)

            let storeFrame = storeButton.frame
            let storeIcon = CALayer()
            storeIcon.contents = Bundle.main.path(forResource: "shopsymbol", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            storeIcon.frame = CGRect(
                x: storeFrame.width / 4,
                y: storeFrame.height / 4,
                width: storeFrame.width / 1.8,
                height: storeFrame.height / 2.25
            )
            storeButton.layer.addSublayer(storeIcon)
        }

        let borderImg = Bundle.main.path(forResource: "heightborder", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
        let screen = UIScreen.main.bounds
        let lineThickness = screen.height / (screen.width / (55.0 / 2.25))
        var lineFrame = CGRect(x: 0, y: 0, width: screen.width, height: lineThickness)

        for line in [line1, line2, line3, line4] {
            line?.anchorPoint = .zero
            line?.contents = borderImg
        }

        line1?.frame = lineFrame
        lineFrame.origin = CGPoint(x: screen.width, y: 0)
        line2?.frame = lineFrame
        line2?.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)

        lineFrame.origin = CGPoint(x: screen.width, y: screen.height)
        line3?.frame = lineFrame
        line3?.transform = CATransform3DMakeRotation(.pi, 0, 0, 1)

        lineFrame.origin = CGPoint(x: 0, y: screen.height)
        line4?.frame = lineFrame
        line4?.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

        if let line2 { view.layer.addSublayer(line2) }
        if let line4 { view.layer.addSublayer(line4) }
        if let line1 { view.layer.addSublayer(line1) }
        if let line3 { view.layer.addSublayer(line3) }
    }

    /// Creates or refreshes the 5 ``GameStateView`` slot cards loaded from ``GameData``.
    private func setUpGameStateViews() {
        let size = view.bounds.size
        let stateSize = CGSize(width: size.width / 1.2, height: size.height / 7)

        if gameStateViews.count == Self.numberOfGameStates {
            for stateView in gameStateViews {
                stateView.setUpSubViews()
            }
        } else {
            var slotFrame = CGRect(origin: CGPoint(x: size.width / 12, y: size.height / 4.5), size: stateSize)
            var views: [GameStateView] = []
            for i in 0..<Self.numberOfGameStates {
                if let data = GameData.loadInstance(withState: Int32(i)) {
                    let stateView = GameStateView(frame: slotFrame, gameStateData: data)
                    stateView.setUpSubViews()
                    view.addSubview(stateView)
                    views.append(stateView)
                }
                slotFrame.origin.y += slotFrame.size.height
            }
            gameStateViews = views
        }
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    /// Releases all subviews and border layers owned by this menu.
    func cleanUpViews() {
        cleanUpGameStateViews()
        selectGameTitle?.removeFromSuperlayer()
        backText?.removeFromSuperlayer()
        backButton?.removeFromSuperview()
        line1?.removeFromSuperlayer()
        line2?.removeFromSuperlayer()
        line3?.removeFromSuperlayer()
        line4?.removeFromSuperlayer()

        selectGameTitle = nil
        backText = nil
        backButton = nil
        line1 = nil
        line2 = nil
        line3 = nil
        line4 = nil
    }

    private func cleanUpGameStateViews() {
        for stateView in gameStateViews {
            stateView.cleanUpView()
        }
    }

    /// Handles taps on slot Play/Create/New buttons, Back, and Store, presenting a confirmation alert before overwriting an existing save.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)

        for stateView in gameStateViews {
            let stateData = stateView.data

            if let playBtn = stateView.play,
               let superview = playBtn.superview,
               superview.convert(playBtn.frame, to: view).contains(point) {
                let loadingVC = LoadingGameScreenVC()
                loadingVC.state = stateData

                guard let parentVC = parent else { return }
                parentVC.addChild(loadingVC)
                loadingVC.didMove(toParent: parentVC)

                parentVC.transition(
                    from: self,
                    to: loadingVC,
                    duration: 0.5,
                    options: .transitionFlipFromBottom,
                    animations: nil
                ) { [weak self] _ in
                    self?.view.removeFromSuperview()
                    self?.removeFromParent()
                }
            } else if let createBtn = stateView.createGame,
                      let superview = createBtn.superview,
                      superview.convert(createBtn.frame, to: view).contains(point) {
                if stateData.filePathExists {
                    dataAlertViewSelected = stateData
                    let alert = UIAlertController(
                        title: "This is the End",
                        message: "You are about to remove game state data and create a new game. Continue?",
                        preferredStyle: .alert
                    )
                    let yesAction = UIAlertAction(title: "Yes", style: .destructive) { [weak self] _ in
                        guard let self else { return }
                        if let selected = self.dataAlertViewSelected {
                            selected.removeFilePath(atState: selected.state)
                        }
                        self.cleanUpGameStateViews()
                        self.setUpGameStateViews()
                        self.dataAlertViewSelected = nil
                    }
                    let noAction = UIAlertAction(title: "No", style: .cancel) { [weak self] _ in
                        self?.dataAlertViewSelected = nil
                    }
                    alert.addAction(yesAction)
                    alert.addAction(noAction)
                    present(alert, animated: true)
                } else {
                    stateData.save(toState: stateData.state)
                    cleanUpGameStateViews()
                    setUpGameStateViews()
                }
            }
        }

        if let backButton, backButton.frame.contains(point), let parentVC = parent {
            let mainMenuVC = MainMenuViewController()
            view.removeFromSuperview()
            removeFromParent()

            parentVC.addChild(mainMenuVC)
            parentVC.view.addSubview(mainMenuVC.view)
            mainMenuVC.didMove(toParent: parentVC)

            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromLeft
            parentVC.view.layer.add(transition, forKey: nil)
        }

        if let storeButton, storeButton.frame.contains(point), let parentVC = parent {
            let storeVC = StoreViewController()
            parentVC.addChild(storeVC)
            parentVC.view.addSubview(storeVC.view)
            storeVC.didMove(toParent: parentVC)

            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromBottom
            storeVC.view.layer.add(transition, forKey: nil)

            view.isUserInteractionEnabled = false
        }
    }

    deinit {
        cleanUpViews()
    }
}
