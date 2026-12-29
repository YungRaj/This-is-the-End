//
//  PowerUp.swift
//  This is the End
//

import SpriteKit

/// All 5 collectible power-up variants spawned from mystery blocks and listed in the Store.
enum PowerUpType: Int, CaseIterable {
    case health
    case attack
    case defense
    case jump
    case run

    /// The texture prefix used for the 4-frame animation (`<assetName>1` through `<assetName>4`).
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

/// An animated collectible power-up sprite node that persists its ``type`` via `NSSecureCoding`.
class PowerUp: SKSpriteNode, CollectableItem {
    /// `SKAction` key for the idle 4-frame loop animation.
    static let actionAnimationKey = "powerUpAnimation"
    /// `SKAction` key for the sparkle pickup animation.
    static let actionDisappearKey = "powerUpDisappear"
    private static let powerUpTypeKey = "powerUpType"

    /// The specific ``PowerUpType`` represented by this node.
    var type: PowerUpType

    override class var supportsSecureCoding: Bool { true }

    /// Initializes a power-up node and starts its repeating 4-frame animation.
    /// - Parameter type: The power-up variant to create.
    init(type: PowerUpType) {
        self.type = type
        super.init(texture: nil, color: .clear, size: .zero)
        setImages()
    }

    /// Decodes a power-up and its ``type`` using `NSSecureCoding`.
    required init?(coder aDecoder: NSCoder) {
        let raw = aDecoder.decodeInteger(forKey: PowerUp.powerUpTypeKey)
        self.type = PowerUpType(rawValue: raw) ?? .health
        super.init(coder: aDecoder)
    }

    /// Encodes the power-up and its ``type`` using `NSSecureCoding`.
    override func encode(with aCoder: NSCoder) {
        super.encode(with: aCoder)
        aCoder.encode(type.rawValue, forKey: PowerUp.powerUpTypeKey)
    }

    /// Starts the repeating 4-frame animation for the current ``type``.
    private func setImages() {
        let textures = (1...4).map { SKTexture(imageNamed: "\(type.assetName)\($0)") }
        let animate = SKAction.repeatForever(SKAction.animate(with: textures, timePerFrame: 0.2))
        run(animate, withKey: PowerUp.actionAnimationKey)
    }

    /// Adds this power-up to ``GameData``, applies immediate gameplay effects for all 5 variants
    /// with arcade floating popups, disables physics, and plays the sparkle removal animation.
    func activate() {
        if let scene = self.scene as? GameScene {
            scene.state?.addPowerUp(self)
            let mods = BadgeModifiers.from()
            let boostDuration = 15.0 * mods.powerUpDurationMultiplier
            switch type {
            case .attack:
                scene.player.hasRifle = true
                scene.showFloatingText("RIFLE UPGRADE!", at: position, color: .cyan)
            case .health:
                if let state = scene.state {
                    state.health = min(mods.maxHealth, state.health + 35)
                }
                scene.showFloatingText("+35 HP!", at: position, color: .green)
            case .run:
                scene.player.speedBoostTimer = boostDuration
                scene.showFloatingText("TURBO SPEED!", at: position, color: .yellow)
            case .jump:
                scene.player.jumpBoostTimer = boostDuration
                scene.showFloatingText("HYPER JUMP!", at: position, color: .orange)
            case .defense:
                scene.player.activateShield(hits: 2)
                scene.showFloatingText("ENERGY SHIELD!", at: position, color: .cyan)
            }
            ParticleFX.spawnCoinBurst(in: scene.level, at: position)
        }
        SoundEngine.shared.play(.powerUp)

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
        run(SKAction.sequence([disappear, remove]), withKey: PowerUp.actionDisappearKey)
    }
}
