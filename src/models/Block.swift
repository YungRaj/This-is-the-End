//
//  Block.swift
//  This is the End
//

import SpriteKit

/// Supported interactive block types in a level.
enum BlockType: Int {
    /// Question-mark block that spawns a randomized collectible when hit from underneath.
    case mystery
    /// Wooden block.
    case wood
    /// Metal block.
    case metal
    /// Coin-dispensing block.
    case coins
}

/// An interactive block node (such as a mystery block) placed above platforms in ``GameScene``.
class Block: SKSpriteNode {
    /// `SKAction` key for the block activation animation.
    static let actionActivateKey = "activate"

    /// Returns the base texture name for a given ``BlockType``.
    static func textureName(for type: BlockType) -> String {
        switch type {
        case .mystery: return "mysteryblock"
        case .wood: return "woodblock"
        case .metal: return "metalblock"
        case .coins: return "coinblock"
        }
    }

    /// The block's behavior variant.
    var type: BlockType = .mystery
    /// `true` once the block has been hit and activated.
    var isActivated: Bool = false
    /// Optional tile coordinate in ``GameLevel/grid`` so shattering a wood crate clears solid grid state.
    var tileCoord: TileCoord?

    /// Activates the block if not already activated, playing its animation and spawning a randomized
    /// ``CollectableItem`` above the block with a random horizontal velocity.
    func activateBlock() {
        guard !isActivated else { return }
        guard type == .mystery || type == .coins else { return }
        isActivated = true

        // Classic arcade-style bump pop when hit from underneath.
        let bump = SKAction.sequence([
            SKAction.moveBy(x: 0, y: size.height * 0.18, duration: 0.07),
            SKAction.moveBy(x: 0, y: -size.height * 0.18, duration: 0.09),
        ])
        run(bump)

        if type == .mystery {
            let textures = [
                SKTexture(imageNamed: "mysteryblock1"),
                SKTexture(imageNamed: "mysteryblock2"),
                SKTexture(imageNamed: "mysteryblock3"),
            ]
            run(SKAction.animate(with: textures, timePerFrame: 0.1), withKey: Block.actionActivateKey)
        }

        let itemSize = CGSize(width: size.width / 1.475, height: size.height / 1.5)
        let itemPosition = CGPoint(x: position.x, y: position.y + size.height * 0.55 + itemSize.height * 0.5)

        let item: SKSpriteNode & CollectableItem = (type == .coins) ? newCoin() : randomItem()
        item.position = itemPosition
        item.size = itemSize
        item.physicsBody = SKPhysicsBody(circleOfRadius: itemSize.width * 0.42)

        let direction: CGFloat = Bool.random() ? 1 : -1
        item.physicsBody?.velocity = CGVector(dx: direction * item.size.width * 2.2, dy: item.size.height * 3.0)
        item.physicsBody?.isDynamic = true
        item.physicsBody?.categoryBitMask = PhysicsCategory.item
        // Items rest on platforms/blocks and never physically obstruct the player or bullets.
        item.physicsBody?.collisionBitMask = PhysicsCategory.platform | PhysicsCategory.block
        item.physicsBody?.contactTestBitMask = PhysicsCategory.player
        item.physicsBody?.allowsRotation = false
        item.physicsBody?.friction = 0

        SoundEngine.shared.play(.coin)
        PlayerSettings.shared.triggerHaptic(.light)

        if let gameScene = scene as? GameScene {
            gameScene.level.addChild(item)
        }
    }

    /// Destroys a `.wood` block with a quick explosion burst when shot by a player bullet,
    /// safely disabling physics and clearing its solid cell in ``GameLevel/grid``.
    func shatter() {
        guard type == .wood else { return }
        disablePhysicsSafely(on: self)
        SoundEngine.shared.play(.explosion)
        if let gameScene = scene as? GameScene {
            if let coord = tileCoord {
                gameScene.clearTile(col: coord.col, row: coord.row)
            }
            ParticleFX.spawnWoodSplinters(in: gameScene.level, at: position)
        }
        let textures = (1...6).map { SKTexture(imageNamed: "explosion_\($0)") }
        let anim = SKAction.animate(with: textures, timePerFrame: 0.08)
        run(SKAction.sequence([anim, SKAction.removeFromParent()]))
    }
}
