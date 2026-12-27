//
//  GameInstanceVC.swift
//  This is the End
//

import SpriteKit
import UIKit

/// Hosts the `SKView` presenting ``GameScene`` and responds to pause, resume, and game-over notifications
/// by presenting ``InterruptGameMenuVC``.
class GameInstanceVC: UIViewController {
    /// Convenience accessor for the controller's root `SKView`.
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

    /// Registers gameplay notification observers, enables multitouch, and presents ``GameScene``.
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
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(levelCompleted(_:)),
            name: .gameLevelCompleted,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(worldCompleted(_:)),
            name: .gameWorldCompleted,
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

    /// Presents the pause ``InterruptGameMenuVC`` overlay if one is not already displayed.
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

    /// Unpauses ``skView`` and resumes 16-bit BGM when ``Foundation/Notification/Name/gameResume`` is posted.
    @objc private func playGame(_ notification: Notification) {
        if notification.name == .gameResume {
            skView.isPaused = false
            SoundEngine.shared.setMusicPaused(false)
        }
    }

    /// Presents the game-over ``InterruptGameMenuVC`` overlay if one is not already displayed.
    @objc private func gameOver(_ notification: Notification) {
        presentInterruptMenu(mode: .gameOver)
    }

    /// Presents the level-complete ``InterruptGameMenuVC`` overlay.
    @objc private func levelCompleted(_ notification: Notification) {
        presentInterruptMenu(mode: .levelCompleted)
    }

    /// Presents the world-complete ``InterruptGameMenuVC`` overlay.
    @objc private func worldCompleted(_ notification: Notification) {
        presentInterruptMenu(mode: .worldCompleted)
    }

    private func presentInterruptMenu(mode: InterruptedGameMode) {
        guard let parentVC = parent else { return }
        if parentVC.children.contains(where: { $0 is InterruptGameMenuVC }) {
            return
        }

        let menu = InterruptGameMenuVC(type: mode)
        parentVC.addChild(menu)
        parentVC.view.addSubview(menu.view)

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
