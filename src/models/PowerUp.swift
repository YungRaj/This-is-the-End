//
//  PowerUp.swift
//  This is the End
//

import SpriteKit

enum PowerUpType: Int, CaseIterable {
    case health
    case attack
    case defense
    case jump
    case run

    var assetName: String {
        switch self {
        case .health: return "Health"
        case .attack: return "Attack"
        case .defense: return "Defense"
        case .jump: return "Jump"
        case .run: return "Run"
        }
    }
}

class PowerUp: SKSpriteNode, CollectableItem {
    static let actionAnimationKey = "powerUpAnimation"
    static let actionDisappearKey = "powerUpDisappear"
    private static let powerUpTypeKey = "powerUpType"

    var type: PowerUpType

    override class var supportsSecureCoding: Bool { true }

    init(type: PowerUpType) {
        self.type = type
        super.init(texture: nil, color: .clear, size: .zero)
        setImages()
    }

    required init?(coder aDecoder: NSCoder) {
        let raw = aDecoder.decodeInteger(forKey: PowerUp.powerUpTypeKey)
        self.type = PowerUpType(rawValue: raw) ?? .health
        super.init(coder: aDecoder)
    }

    override func encode(with aCoder: NSCoder) {
        super.encode(with: aCoder)
        aCoder.encode(type.rawValue, forKey: PowerUp.powerUpTypeKey)
    }

    private func setImages() {
        let textures = (1...4).map { SKTexture(imageNamed: "\(type.assetName)\($0)") }
        let animate = SKAction.repeatForever(SKAction.animate(with: textures, timePerFrame: 0.2))
        run(animate, withKey: PowerUp.actionAnimationKey)
    }

    func activate() {
        if let scene = self.scene as? GameScene {
            scene.state?.addPowerUp(self)
        }

        removeAllActions()
        physicsBody = nil

        let textures = [
            SKTexture(imageNamed: "sparkle1"),
            SKTexture(imageNamed: "sparkle2"),
            SKTexture(imageNamed: "sparkle3"),
        ]
        let disappear = SKAction.animate(with: textures, timePerFrame: 0.2)
        let remove = SKAction.run { [weak self] in
            self?.removeFromParent()
        }
        run(SKAction.sequence([disappear, remove]), withKey: PowerUp.actionDisappearKey)
    }
}
