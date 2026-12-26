//
//  GameInfoPanel.swift
//  This is the End
//

import SpriteKit

/// Identifies which HUD statistic a ``GameInfoPanel`` displays and observes.
enum GameInfoPanelType: Int {
    case score
    case world
    case coins
    case lives
    case level
    case health

    /// The `Notification.Name` observed by this panel for live updates.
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

    /// `true` for zero-padded displays (currently `.score` only).
    var shouldFillEmptyDigitsWithZeros: Bool {
        self == .score
    }

    /// Pixel-art label texture filename for this HUD panel.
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

/// Composite SpriteKit HUD panel pairing a pixel-art title label with an auto-updating ``SKNumberNode``.
class GameInfoPanel: SKSpriteNode {
    private let type: GameInfoPanelType
    private var titleNode: SKSpriteNode!
    private var valueNode: SKNumberNode!
    private weak var state: GameData?

    /// Creates a HUD panel bound to `type` and initialized from `state`.
    /// - Parameters:
    ///   - type: The HUD statistic to display.
    ///   - position: Center position in ``GameScene`` coordinates.
    ///   - size: Total panel bounding box.
    ///   - state: Active ``GameData`` providing the initial value.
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

    /// Reads the initial numeric value for ``type`` from ``state``.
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

    /// Builds the title sprite and ``SKNumberNode`` and subscribes to `NotificationCenter`.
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

    /// Updates ``valueNode`` when the corresponding ``GameData`` property posts a notification.
    @objc private func updateValue(_ notification: Notification) {
        if notification.name == type.notificationName, let number = notification.object as? NSNumber {
            valueNode.number = number.intValue
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
