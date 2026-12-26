//
//  Block.swift
//  This is the End
//

import SpriteKit

enum BlockType: Int {
    case mystery
    case wood
    case metal
    case coins
}

class Block: SKSpriteNode {
    static let actionActivateKey = "activate"

    var type: BlockType = .mystery
    var isActivated: Bool = false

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
