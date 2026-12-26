//
//  Enemy.swift
//  This is the End
//

import SpriteKit

enum EnemyType: Int {
    case alien
    case robot
    case cyborg
}

enum EnemyState: Int {
    case idle
    case defend
    case attack
}

class Enemy: SKSpriteNode, MovingObject {
    var enemyType: EnemyType = .alien
    var state: EnemyState = .idle
    var health: Int32 = 0
    var attackPower: Int32 = 0
    var canMove: Bool = false
    var canAttack: Bool = false
    var canJump: Bool = false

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

    func action() {}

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
