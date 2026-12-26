//
//  GameStateView.swift
//  This is the End
//

import UIKit

class GameStateView: UIView {
    let data: GameData
    var stateText: CALayer?
    var worldText: CALayer?
    var worldNum: CALayer?
    var worldBackground: CALayer?
    var createGame: UIButton?
    var createText: CALayer?
    var play: UIButton?
    var playText: CALayer?

    init(frame: CGRect, gameStateData data: GameData) {
        self.data = data
        super.init(frame: frame)
        setUpData()
    }

    required init?(coder: NSCoder) {
        self.data = GameData()
        super.init(coder: coder)
    }

    private func setUpData() {
        if stateText == nil { stateText = CALayer() }
        if worldText == nil { worldText = CALayer() }
        if worldNum == nil { worldNum = CALayer() }
        if worldBackground == nil { worldBackground = CALayer() }
        if createGame == nil { createGame = UIButton(type: .custom) }
        if createText == nil { createText = CALayer() }
        if play == nil { play = UIButton(type: .custom) }
        if playText == nil { playText = CALayer() }
    }

    func setUpSubViews() {
        setUpData()

        let buttonImage = UIImage(named: "button.png")
        let gameStateImage = Bundle.main
            .path(forResource: "gamestate\(data.state)", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        backgroundColor = UIColor(white: 0.3, alpha: 1.0)

        let size = frame.size
        layer.borderColor = UIColor.green.cgColor
        layer.borderWidth = size.height / 20

        if let stateText {
            stateText.frame = CGRect(x: size.width / 25, y: size.height / 5, width: size.width / 4, height: size.height / 1.75)
            stateText.contents = gameStateImage
            layer.addSublayer(stateText)
        }

        let createFrame = CGRect(x: size.width * 0.8, y: size.height / 6, width: size.width / 6, height: size.height / 1.5)
        let subViewSize = createFrame.size
        let subframe = CGRect(
            x: subViewSize.width / 6,
            y: subViewSize.height / 6,
            width: subViewSize.width / 1.5,
            height: subViewSize.height / 1.5
        )

        if let createGame {
            createGame.frame = createFrame
            createGame.setBackgroundImage(buttonImage, for: .normal)
            addSubview(createGame)
        }

        let createImage = Bundle.main.path(forResource: "create", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
        let newImage = Bundle.main.path(forResource: "new", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        createText?.frame = subframe

        if data.filePathExists {
            let worldImage = Bundle.main.path(forResource: "world", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            if let worldText {
                worldText.frame = CGRect(x: size.width * 0.38, y: size.height / 6, width: size.width / 10, height: size.height / 6)
                worldText.contents = worldImage
                layer.addSublayer(worldText)
            }

            let worldNumImage = UIImage(named: "\(data.worlds).png")?.cgImage
            if let worldNum {
                worldNum.frame = CGRect(x: size.width * 0.5, y: size.height / 6, width: size.width / 50, height: size.height / 6)
                worldNum.contents = worldNumImage
                layer.addSublayer(worldNum)
            }

            let worldBgImage = Bundle.main
                .path(forResource: "background\(data.worlds)_thumb", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            if let worldBackground {
                worldBackground.frame = CGRect(x: size.width * 0.39, y: size.height / 2.25, width: size.width / 8, height: size.height / 2)
                worldBackground.contents = worldBgImage
                layer.addSublayer(worldBackground)
            }

            let playImage = Bundle.main.path(forResource: "play", ofType: "png")
                .flatMap { UIImage(contentsOfFile: $0)?.cgImage }
            if let play {
                play.setBackgroundImage(buttonImage, for: .normal)
                play.frame = CGRect(x: size.width * 0.6, y: size.height / 6, width: size.width / 6, height: size.height / 1.5)
                addSubview(play)
                if let playText {
                    playText.frame = subframe
                    playText.contents = playImage
                    play.layer.addSublayer(playText)
                }
            }

            createText?.contents = newImage
        } else {
            createText?.contents = createImage
        }

        if let createText {
            createGame?.layer.addSublayer(createText)
        }
    }

    func cleanUpView() {
        stateText?.removeFromSuperlayer()
        worldText?.removeFromSuperlayer()
        worldNum?.removeFromSuperlayer()
        worldBackground?.removeFromSuperlayer()
        createText?.removeFromSuperlayer()
        playText?.removeFromSuperlayer()
        createGame?.removeFromSuperview()
        play?.removeFromSuperview()

        stateText = nil
        worldText = nil
        worldNum = nil
        worldBackground = nil
        createText = nil
        playText = nil
        createGame = nil
        play = nil
    }

    deinit {
        cleanUpView()
    }
}
