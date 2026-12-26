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

    /// The block's behavior variant.
    var type: BlockType = .mystery
    /// `true` once the block has been hit and activated.
    var isActivated: Bool = false

    /// Activates the block if not already activated, playing its animation and spawning a randomized
    /// ``CollectableItem`` above the block with a random horizontal velocity.
    func activateBlock() {
        guard !isActivated else { return }
        isActivated = true

        guard type == .mystery else { return }

        let textures = [
            SKTexture(imageNamed: "mysteryblock1"),
            SKTexture(imageNamed: "mysteryblock2"),
            SKTexture(imageNamed: "mysteryblock3"),
        ]
        run(SKAction.animate(with: textures, timePerFrame: 0.1), withKey: Block.actionActivateKey)

        let itemSize = CGSize(width: size.width / 1.475, height: size.height / 1.5)
        let itemPosition = CGPoint(x: position.x, y: position.y + size.width / 2 + itemSize.height / 2)

        let item = randomItem()
        item.position = itemPosition
        item.size = itemSize

        if let badge = item as? Badge {
            badge.physicsBody = SKPhysicsBody(texture: SKTexture(imageNamed: badge.type.assetName), size: badge.size)
        } else if let powerUp = item as? PowerUp {
            powerUp.physicsBody = SKPhysicsBody(
                texture: SKTexture(imageNamed: "\(powerUp.type.assetName)1"), size: powerUp.size)
        } else if let coin = item as? Coin {
            coin.physicsBody = SKPhysicsBody(texture: SKTexture(imageNamed: "Coin1"), size: coin.size)
        }

        let direction: CGFloat = Bool.random() ? 1 : -1
        item.physicsBody?.velocity = CGVector(dx: direction * item.size.width * 2, dy: 0)
        item.physicsBody?.isDynamic = true
        item.physicsBody?.categoryBitMask = PhysicsCategory.item
        item.physicsBody?.contactTestBitMask = 0xFFFF_FFFF ^ PhysicsCategory.item
        item.physicsBody?.allowsRotation = false
        item.physicsBody?.friction = 0

        if let gameScene = scene as? GameScene {
            gameScene.level.addChild(item)
        }
    }
}
