//
//  Coin.swift
//  This is the End
//

import SpriteKit

/// An animated spinning coin collectible that increments ``GameData/coins`` when picked up.
class Coin: SKSpriteNode, CollectableItem {
    /// `SKAction` key for the repeating 4-frame spin animation.
    static let actionAnimationKey = "coinAnimation"
    /// `SKAction` key for the sparkle pickup animation.
    static let actionDisappearKey = "coinDisappear"

    /// Creates a coin node and starts its 4-frame spinning animation.
    init() {
        super.init(texture: nil, color: .clear, size: .zero)
        setImages()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }

    /// Starts the repeating 4-frame spin animation (`Coin1`–`Coin4`).
    private func setImages() {
        let textures = (1...4).map { SKTexture(imageNamed: "Coin\($0)") }
        let animate = SKAction.repeatForever(SKAction.animate(with: textures, timePerFrame: 0.2))
        run(animate, withKey: Coin.actionAnimationKey)
    }

    /// Increments the active game state's coin count and plays the sparkle removal animation.
    func activate() {
        if let scene = self.scene as? GameScene, let state = scene.state {
            let gain = 1 + BadgeModifiers.from().bonusCoinsPerPickup
            state.coins += gain
            StoreWallet.shared.addCoins(Int(gain))
            Task { @MainActor in _ = GameCenterManager.shared.record(coins: Int(gain)) }
            ParticleFX.spawnCoinBurst(in: scene.level, at: position)
        }
        SoundEngine.shared.play(.coin)

        removeAllActions()
        disablePhysicsSafely(on: self)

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
