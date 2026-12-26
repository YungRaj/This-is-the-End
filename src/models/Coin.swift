//
//  Coin.swift
//  This is the End
//

import SpriteKit

class Coin: SKSpriteNode, CollectableItem {
    static let actionAnimationKey = "coinAnimation"
    static let actionDisappearKey = "coinDisappear"

    init() {
        super.init(texture: nil, color: .clear, size: .zero)
        setImages()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }

    private func setImages() {
        let textures = (1...4).map { SKTexture(imageNamed: "Coin\($0)") }
        let animate = SKAction.repeatForever(SKAction.animate(with: textures, timePerFrame: 0.2))
        run(animate, withKey: Coin.actionAnimationKey)
    }

    func activate() {
        if let scene = self.scene as? GameScene, let state = scene.state {
            state.coins += 1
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
        run(SKAction.sequence([disappear, remove]), withKey: Coin.actionDisappearKey)
    }
}
