//
//  Bullet.swift
//  This is the End
//

import SpriteKit

class Bullet: SKSpriteNode {
    weak var delegate: BulletDelegate?

    init(name: String, size: CGSize) {
        let texture = SKTexture(imageNamed: "\(name).png")
        super.init(texture: texture, color: .clear, size: size)
        self.name = name

        let body = SKPhysicsBody(texture: texture, size: size)
        body.allowsRotation = false
        body.affectedByGravity = false
        body.mass = 0.5
        self.physicsBody = body
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }

    func shoot(at point: CGPoint) {
        let body = scene?.physicsWorld.body(at: point)

        if body == nil || ((body?.categoryBitMask ?? 0) & PhysicsCategory.enemy) != 0 {
            position = point
            physicsBody?.velocity = CGVector(dx: 400 * xScale, dy: 0)
        } else {
            physicsBody = nil
            texture = nil
            position = point
            explode()
        }
    }

    func explode() {
        let deathTextures = (1...6).map { SKTexture(imageNamed: "explosion_\($0)") }

        guard let gameScene = scene as? GameScene else {
            removeFromParent()
            delegate?.removeBullet(self)
            return
        }

        let explodeNode = SKSpriteNode()
        explodeNode.position = gameScene.convert(position, to: gameScene.level)
        explodeNode.size = CGSize(width: size.width, height: size.width)

        physicsBody = nil

        let explosionSprite = SKAction.run {
            gameScene.level.addChild(explodeNode)
            let anim = SKAction.animate(with: deathTextures, timePerFrame: 0.2)
            explodeNode.run(SKAction.sequence([anim, SKAction.removeFromParent()]))
        }

        let removeSelf = SKAction.run { [weak self] in
            guard let self else { return }
            self.removeFromParent()
            self.delegate?.removeBullet(self)
        }

        run(SKAction.sequence([explosionSprite, removeSelf]))
    }
}
