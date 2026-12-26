//
//  TITEViewController.swift
//  This is the End
//

import UIKit

/// Root container `UIViewController` that manages all child screen transitions,
/// tracks Game Center authentication state, and persists the active ``GameData`` on save notifications.
class TITEViewController: UIViewController {
    /// `true` once the local `GKLocalPlayer` has authenticated with Game Center.
    var gameCenterEnabled: Bool = false
    /// The save slot currently selected for active gameplay.
    var gameDataSelected: GameData?

    /// Subscribes to ``Foundation/Notification/Name/gameSave`` and embeds ``MainMenuViewController``.
    override func viewDidLoad() {
        super.viewDidLoad()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(save),
            name: .gameSave,
            object: nil
        )

        view.isUserInteractionEnabled = true
        view.isMultipleTouchEnabled = true

        let mainMenuVC = MainMenuViewController()
        addChild(mainMenuVC)
        view.addSubview(mainMenuVC.view)
        mainMenuVC.didMove(toParent: self)
    }

    /// Persists ``gameDataSelected`` to its slot on disk when triggered by ``Foundation/Notification/Name/gameSave``.
    @objc private func save() {
        if let selected = gameDataSelected {
            selected.save(toState: selected.state)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
