//
//  Bullet.swift
//  This is the End
//

import SpriteKit

/// A gravity-free projectile fired by ``Player`` that damages enemies or explodes on terrain impact.
class Bullet: SKSpriteNode {
    /// Delegate notified when this bullet is removed from the scene.
    weak var delegate: BulletDelegate?

    /// Creates a projectile sprite with a texture-based physics body.
    /// - Parameters:
    ///   - name: Base image name (e.g., `"player_bullet"`).
    ///   - size: Desired sprite dimensions in scene points.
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

    /// Launches the bullet from `point` in the direction of `xScale`, or explodes immediately
    /// if the spawn point is obstructed by non-enemy geometry.
    /// - Parameter point: Launch position in scene coordinates.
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

    /// Spawns a 6-frame explosion sprite in ``GameScene/level`` at the bullet's current position
    /// and removes this bullet from the scene and its ``delegate``.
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
