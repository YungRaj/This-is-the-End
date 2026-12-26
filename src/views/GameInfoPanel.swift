//
//  GameInfoPanel.swift
//  This is the End
//

import SpriteKit

enum GameInfoPanelType: Int {
    case score
    case world
    case coins
    case lives
    case level
    case health

    var notificationName: Notification.Name {
        switch self {
        case .coins: return .gameCoins
        case .lives: return .gameLives
        case .score: return .gameScore
        case .world: return .gameWorld
        case .level: return .gameLevel
        case .health: return .gameHealth
        }
    }

    var shouldFillEmptyDigitsWithZeros: Bool {
        self == .score
    }

    var titleImageName: String {
        switch self {
        case .coins: return "coinsw.png"
        case .lives: return "livesw.png"
        case .score: return "scorew.png"
        case .world: return "worldw.png"
        case .level: return "levelw.png"
        case .health: return "healthw.png"
        }
    }
}

class GameInfoPanel: SKSpriteNode {
    private let type: GameInfoPanelType
    private var titleNode: SKSpriteNode!
    private var valueNode: SKNumberNode!
    private weak var state: GameData?

    init(type: GameInfoPanelType, position: CGPoint, size: CGSize, state: GameData?) {
        self.type = type
        self.state = state
        super.init(texture: nil, color: .clear, size: size)
        self.position = position
        setUpInfoPanel()
    }

    required init?(coder aDecoder: NSCoder) {
        self.type = .score
        super.init(coder: aDecoder)
    }

    private func valueFromState() -> Int {
        guard let state else { return 0 }
        switch type {
        case .coins: return Int(state.coins)
        case .lives: return Int(state.lives)
        case .score: return Int(state.score)
        case .world: return Int(state.worlds)
        case .level: return Int(state.levels)
        case .health: return Int(state.health)
        }
    }

    private func setUpInfoPanel() {
        let texture = SKTexture(imageNamed: type.titleImageName)
        titleNode = SKSpriteNode(texture: texture)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateValue(_:)),
            name: type.notificationName,
            object: nil
        )

        let aspect = texture.size().height > 0 ? texture.size().width / texture.size().height : 1.0
        titleNode.size = CGSize(width: size.height * aspect, height: size.height)
        titleNode.position = CGPoint(x: -size.width / 2 + titleNode.size.width / 2, y: 0)

        let remainingWidth = size.width - titleNode.size.width
        let numDigits = Int(remainingWidth / size.height)
        valueNode = SKNumberNode(
            number: valueFromState(),
            size: CGSize(width: remainingWidth, height: size.height),
            position: CGPoint(x: ((remainingWidth / 2) + titleNode.size.width) - size.width / 2, y: 0),
            sizeOfDigit: CGSize(width: size.height, height: size.height),
            numberOfDigits: numDigits,
            shouldFillEmptyDigitsWithZeros: type.shouldFillEmptyDigitsWithZeros
        )

        addChild(titleNode)
        addChild(valueNode)
    }

    @objc private func updateValue(_ notification: Notification) {
        if notification.name == type.notificationName, let number = notification.object as? NSNumber {
            valueNode.number = number.intValue
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
