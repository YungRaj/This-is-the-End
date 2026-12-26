//
//  GameInstanceVC.swift
//  This is the End
//

import SpriteKit
import UIKit

class GameInstanceVC: UIViewController {
    var skView: SKView {
        view as! SKView
    }

    override func loadView() {
        view = SKView(frame: UIScreen.main.bounds)
    }

    private func gameData() -> GameData? {
        (parent as? TITEViewController)?.gameDataSelected
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpGame()
    }

    private func setUpGame() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pauseGame(_:)),
            name: .gamePause,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playGame(_:)),
            name: .gameResume,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(gameOver(_:)),
            name: .gameOver,
            object: nil
        )

        skView.isMultipleTouchEnabled = true
        skView.isUserInteractionEnabled = true

        if skView.scene == nil {
            let scene = GameScene(size: view.frame.size, gameStateData: gameData())
            scene.isUserInteractionEnabled = true
            scene.scaleMode = .resizeFill
            skView.presentScene(scene)
        }
    }

    @objc private func pauseGame(_ notification: Notification) {
        guard notification.name == .gamePause, let parentVC = parent else { return }
        if parentVC.children.contains(where: { $0 is InterruptGameMenuVC }) {
            return
        }

        let pausedMenu = InterruptGameMenuVC(type: .paused)
        parentVC.addChild(pausedMenu)
        parentVC.view.addSubview(pausedMenu.view)

        let transition = CATransition()
        transition.duration = 0.5
        transition.type = .fade
        view.window?.layer.add(transition, forKey: nil)
    }

    @objc private func playGame(_ notification: Notification) {
        if notification.name == .gameResume {
            skView.isPaused = false
        }
    }

    @objc private func gameOver(_ notification: Notification) {
        guard notification.name == .gameOver, let parentVC = parent else { return }
        if parentVC.children.contains(where: { $0 is InterruptGameMenuVC }) {
            return
        }

        let gameOverMenu = InterruptGameMenuVC(type: .gameOver)
        parentVC.addChild(gameOverMenu)
        parentVC.view.addSubview(gameOverMenu.view)

        let transition = CATransition()
        transition.duration = 0.5
        transition.type = .reveal
        view.window?.layer.add(transition, forKey: nil)
    }

    deinit {
        if isViewLoaded, let sk = view as? SKView {
            sk.scene?.removeAllActions()
            sk.scene?.removeAllChildren()
            sk.presentScene(nil)
        }
        NotificationCenter.default.removeObserver(self)
    }
}
