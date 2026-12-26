//
//  TITEViewController.swift
//  This is the End
//

import UIKit

class TITEViewController: UIViewController {
    var gameCenterEnabled: Bool = false
    var gameDataSelected: GameData?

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

    @objc private func save() {
        if let selected = gameDataSelected {
            selected.save(toState: selected.state)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
