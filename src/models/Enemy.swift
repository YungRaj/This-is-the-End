//
//  Enemy.swift
//  This is the End
//

import SpriteKit

/// Archetype classification for enemies in a level.
enum EnemyType: Int {
    case alien
    case robot
    case cyborg
}

/// High-level behavioral AI state for an ``Enemy``.
enum EnemyState: Int {
    case idle
    case defend
    case attack
}

/// An enemy character sprite node (`taserBot`, `missileBot`, `alienA`) conforming to ``MovingObject``.
class Enemy: SKSpriteNode, MovingObject {
    /// Archetype of this enemy (determines death animation and behavior).
    var enemyType: EnemyType = .alien
    /// Current AI state.
    var state: EnemyState = .idle
    /// Remaining hit points.
    var health: Int32 = 0
    /// Base attack damage.
    var attackPower: Int32 = 0
    /// Whether this enemy is permitted to patrol horizontally.
    var canMove: Bool = false
    /// Whether this enemy is permitted to fire or attack.
    var canAttack: Bool = false
    /// Whether this enemy is permitted to jump.
    var canJump: Bool = false

    /// Initializes an enemy sprite with its `<name>_stand.png` texture and physics body.
    /// - Parameters:
    ///   - name: Sprite prefix (e.g., `"taserBot"`, `"missileBot"`).
    ///   - size: Desired sprite dimensions in scene points.
    ///   - type: The enemy's ``EnemyType``.
    init(name: String, size: CGSize, type: EnemyType) {
        let texture = SKTexture(imageNamed: "\(name)_stand.png")
        super.init(texture: texture, color: .clear, size: size)
        self.enemyType = type
        self.name = name

        let body = SKPhysicsBody(texture: texture, size: size)
        body.allowsRotation = false
        body.mass = 3.0
        self.physicsBody = body
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }

    /// Per-frame enemy AI update hook.
    func action() {}

    /// Plays the 6-frame explosion animation, disables physics, and removes the enemy from its parent node.
    func death() {
        if enemyType == .alien {
            let deathTextures = (1...6).map { SKTexture(imageNamed: "explosion_\($0)") }
            size = CGSize(width: size.width, height: size.width)
            physicsBody = nil

            let anim = SKAction.animate(with: deathTextures, timePerFrame: 0.2)
            let completion = SKAction.run { [weak self] in
                self?.removeFromParent()
            }
            run(SKAction.sequence([anim, completion]))
        }
    }
}
