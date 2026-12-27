//
//  Bullet.swift
//  This is the End
//

import SpriteKit

/// A gravity-free projectile fired by ``Player`` that damages enemies or explodes on terrain impact.
class Bullet: SKSpriteNode {
    /// Delegate notified when this bullet is removed from the scene.
    weak var delegate: BulletDelegate?
    /// `true` if fired by an ``Enemy`` rather than ``Player``.
    var isEnemyBullet: Bool = false
    /// Damage dealt on impact.
    var damage: Int32 = 1

    /// Creates a projectile sprite with a texture-based physics body.
    /// - Parameters:
    ///   - name: Base image name (e.g., `"player_bullet"`, `"missileBot_missile"`).
    ///   - size: Desired sprite dimensions in scene points.
    ///   - isEnemyBullet: Whether this projectile belongs to an enemy.
    ///   - damage: Hit points deducted on impact.
    init(name: String, size: CGSize, isEnemyBullet: Bool = false, damage: Int32 = 1) {
        self.isEnemyBullet = isEnemyBullet
        self.damage = damage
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

    /// Launches the bullet from `point` in `direction` (`-1` left, `+1` right) at `speed`,
    /// or explodes immediately if the spawn point is obstructed by non-target geometry.
    /// - Parameters:
    ///   - point: Launch position in scene coordinates.
    ///   - direction: Horizontal travel direction (`-1` for left, `+1` for right).
    ///   - speed: Horizontal travel speed in points per second (defaults to `400`).
    func shoot(at point: CGPoint, direction: CGFloat = 1, speed: CGFloat = 400) {
        let body = scene?.physicsWorld.body(at: point)
        let solidWallMask = PhysicsCategory.platform | PhysicsCategory.block
        let blockedByWall = ((body?.categoryBitMask ?? 0) & solidWallMask) != 0

        if !blockedByWall {
            position = point
            physicsBody?.velocity = CGVector(dx: speed * direction, dy: 0)
        } else {
            disablePhysicsSafely(on: self)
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

        disablePhysicsSafely(on: self)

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
