//
//  Player.swift
//  This is the End
//

import Foundation
import GameKit
import SpriteKit
import UIKit

/// Finite-state-machine states governing Storm Six's animations and transitions.
enum PlayerState: Int {
    /// Grounded and stationary.
    case standing
    /// Airborne or transitioning with no active animation.
    case idle
    /// Walking left or right without firing.
    case walking
    /// Stationary firing animation.
    case fire
    /// Simultaneous walking and firing (run-and-gun).
    case fireAndWalking
    /// Mid-jump arc animation.
    case jumping
}

/// The playable protagonist (**Storm Six**), combining SpriteKit movement/combat animations,
/// active projectile tracking, Game Center achievement reporting, and `NSSecureCoding` persistence.
class Player: SKSpriteNode, MovingObject, BulletDelegate {
    /// `SKAction` key for the jump sequence.
    static let actionJumpKey = "jump"
    /// `SKAction` key for the 8-frame walk cycle.
    static let actionWalkKey = "walk"
    /// `SKAction` key for stationary firing.
    static let actionFireKey = "fire"
    /// `SKAction` key for the run-and-gun sequence.
    static let actionWalkAndFireKey = "walkAndFire"
    /// `SKAction` key for returning to the default horizontal camera anchor.
    static let actionReturnToOriginalPositionKey = "returnToOriginalPosition"
    /// `SKAction` key for the 5-frame death animation.
    static let actionDeathKey = "death"

    private static let highScoreKey = "highScore"
    private static let achievementsKey = "achievements"

    override class var supportsSecureCoding: Bool { true }

    /// Weak reference to the active save slot's ``GameData``.
    weak var state: GameData?
    /// Current animation/behavior state in the player FSM.
    var currentState: PlayerState = .standing
    /// Highest score recorded across sessions.
    var highScore: Int64 = 0
    /// Currently active ``Bullet`` projectiles owned by the player.
    var bullets: [Bullet] = []
    /// `true` when the player's vertical velocity is effectively zero (grounded).
    var isStanding: Bool = false
    /// Signals the run-and-gun loop to exit cleanly when the fire button is released.
    var shouldExitMoveAndAttack: Bool = false
    private var achievements: [Achievement] = []

    /// Loads Storm Six's default standing texture from the app bundle.
    private static func defaultTexture() -> SKTexture? {
        if let path = Bundle.main.path(forResource: "stormSix_standing_1", ofType: "png"),
           let image = UIImage(contentsOfFile: path) {
            return SKTexture(image: image)
        }
        return SKTexture(imageNamed: "stormSix_standing_1.png")
    }

    /// Creates a new ``Player`` sprite with Storm Six's standing texture.
    init() {
        super.init(texture: Self.defaultTexture(), color: .white, size: .zero)
    }

    /// Decodes a persisted ``Player`` profile (`highScore` and `achievements`) via `NSSecureCoding`.
    required init?(coder decoder: NSCoder) {
        super.init(texture: Self.defaultTexture(), color: .white, size: .zero)
        highScore = decoder.decodeInt64(forKey: Self.highScoreKey)
        let decoded = decoder.decodeObject(
            of: [NSArray.self, NSMutableArray.self, Achievement.self],
            forKey: Self.achievementsKey
        ) as? [Achievement]
        achievements = decoded ?? []
        bullets = []
    }

    /// Encodes `highScore` and `achievements` via `NSSecureCoding`.
    override func encode(with encoder: NSCoder) {
        encoder.encode(highScore, forKey: Self.highScoreKey)
        encoder.encode(achievements as NSArray, forKey: Self.achievementsKey)
    }

    /// Returns the file path for the archived `player` profile in `NSDocumentDirectory`.
    static func filePath() -> String {
        let docs = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        return (docs as NSString).appendingPathComponent("player")
    }

    /// Loads the persisted ``Player`` instance from disk, or creates a fresh `"stormSix"` instance.
    static func loadPlayerInstance() -> Player {
        if let data = try? Data(contentsOf: URL(fileURLWithPath: filePath())) {
            let allowed: [AnyClass] = [Player.self, NSArray.self, NSMutableArray.self, Achievement.self]
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: allowed, from: data) as? Player {
                decoded.name = "stormSix"
                return decoded
            }
        }
        let instance = Player()
        instance.name = "stormSix"
        return instance
    }

    /// Archives and atomically writes the player profile to disk.
    func savePlayer() {
        if let encoded = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true) {
            try? encoded.write(to: URL(fileURLWithPath: Self.filePath()), options: .atomic)
        }
    }

    /// Records a newly unlocked ``Achievement`` and reports all achievements to Game Center.
    /// - Parameter achievement: The unlocked ``Achievement`` to report.
    func addAchievement(_ achievement: Achievement) {
        achievements.append(achievement)
        GKAchievement.report(achievements) { _ in }
    }

    /// Per-frame update driven by ``GameScene/update(_:)``.
    ///
    /// Checks out-of-bounds game over, updates grounded status, applies horizontal velocity from
    /// touch controls, transitions the 6-state FSM, and cleans up off-screen projectiles.
    func action() {
        guard let scene = self.scene as? GameScene else { return }

        if !intersects(scene) {
            scene.gameOver()
        }

        let playerVelocityY = physicsBody?.velocity.dy ?? 0

        if !(abs(playerVelocityY) > 0.000005) {
            isStanding = true
            if currentState == .idle {
                currentState = .standing
            }
        } else if playerVelocityY != 0 {
            isStanding = false
            if currentState == .standing {
                currentState = .idle
            }
        }

        let isRightSelected = scene.rightButton.isSelected
        let isLeftSelected = scene.leftButton.isSelected
        let currentXScale = xScale

        if isRightSelected && !isLeftSelected {
            if currentXScale != 1.0 {
                xScale = 1.0
            } else {
                let velocity = CGVector(dx: size.width * (18 * kFrameRate / 667), dy: playerVelocityY)
                physicsBody?.velocity = checkAllCollisions(self) ? CGVector(dx: 0, dy: playerVelocityY) : velocity
            }
        } else if isLeftSelected && !isRightSelected {
            if currentXScale != -1.0 {
                xScale = -1.0
            } else {
                let velocity = CGVector(dx: -size.width * (18 * kFrameRate / 667), dy: playerVelocityY)
                physicsBody?.velocity = checkAllCollisions(self) ? CGVector(dx: 0, dy: playerVelocityY) : velocity
            }
        } else if !isLeftSelected && !isRightSelected {
            physicsBody?.velocity = CGVector(dx: 0, dy: playerVelocityY)
        }

        let wantsToMove = isLeftSelected != isRightSelected
        let fire = scene.fireButton.isSelected
        let jump = scene.jumpButton.isSelected
        let standing = isStanding

        switch currentState {
        case .standing:
            if wantsToMove && fire {
                moveAndAttack()
                currentState = .fireAndWalking
            } else if wantsToMove {
                move()
                currentState = .walking
            } else if fire {
                attack()
                currentState = .fire
            } else if jump {
                self.jump()
                currentState = .jumping
            }

        case .idle:
            if wantsToMove && fire {
                moveAndAttack()
                currentState = .fireAndWalking
            } else if wantsToMove {
                move()
                currentState = .walking
            } else if !wantsToMove && !fire {
                texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            } else if fire {
                attack()
                currentState = .fire
            }

        case .fire:
            if wantsToMove && fire {
                moveAndAttack()
                currentState = .fireAndWalking
            } else if wantsToMove && !fire {
                move()
                currentState = .walking
            } else if jump && standing && !fire {
                self.jump()
                currentState = .jumping
            }

        case .fireAndWalking:
            if !wantsToMove && fire {
                attack()
                currentState = .fire
            } else if wantsToMove && !fire {
                shouldExitMoveAndAttack = true
                move()
                currentState = .walking
            } else if !wantsToMove && !fire {
                removeAction(forKey: Self.actionWalkAndFireKey)
                updateState()
                texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            } else if jump && standing {
                self.jump()
                currentState = .jumping
            }

        case .walking:
            if wantsToMove && fire {
                moveAndAttack()
                currentState = .fireAndWalking
            } else if !wantsToMove && fire {
                attack()
                currentState = .fire
            } else if !wantsToMove && !fire {
                removeAction(forKey: Self.actionWalkKey)
                updateState()
                texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            } else if jump && standing {
                self.jump()
                currentState = .jumping
            }

        case .jumping:
            if wantsToMove && fire {
                moveAndAttack()
                currentState = .fireAndWalking
            } else if !wantsToMove && fire {
                attack()
                currentState = .fire
            }
        }

        trashBullets()
    }

    /// Runs the 8-frame walking animation (`stormSix_walkP_1`–`stormSix_walkP_8`).
    func move() {
        if shouldExitMoveAndAttack || action(forKey: Self.actionWalkKey) != nil {
            return
        }
        removeAllActions()

        let walkTextures = (1...8).map { SKTexture(imageNamed: "stormSix_walkP_\($0)") }
        let walk = SKAction.animate(with: walkTextures, timePerFrame: 0.2)
        let done = SKAction.run { [weak self] in
            self?.updateState()
        }
        run(SKAction.sequence([walk, done]), withKey: Self.actionWalkKey)
    }

    /// Instantiates a ``Bullet`` in front of Storm Six's weapon, adds it to the scene, and increments `shotsFired`.
    private func spawnBullet() {
        guard let parentNode = parent, let grandParent = parentNode.parent else { return }

        let bullet = Bullet(name: "player_bullet", size: CGSize(width: size.height / 4, height: size.height / 6))
        bullet.delegate = self
        bullet.xScale = xScale
        let mask = PhysicsCategory.platform | PhysicsCategory.enemy | PhysicsCategory.player | PhysicsCategory.block
        bullet.physicsBody?.categoryBitMask = PhysicsCategory.bullet
        bullet.physicsBody?.collisionBitMask = mask
        bullet.physicsBody?.contactTestBitMask = mask

        let rawPoint = CGPoint(x: position.x + (xScale * size.width * 0.35), y: position.y)
        let shootPoint = parentNode.convert(rawPoint, to: grandParent)

        bullets.append(bullet)
        grandParent.addChild(bullet)
        bullet.shoot(at: shootPoint)

        if let state {
            state.shotsFired += 1
        }
    }

    /// Plays the stationary firing animation and spawns a ``Bullet``.
    func attack() {
        if action(forKey: Self.actionFireKey) != nil {
            return
        }
        removeAllActions()

        let fireTextures = (1...2).map { SKTexture(imageNamed: "stormSix_standing_\($0)") }
        let bulletAction = SKAction.run { [weak self] in
            self?.spawnBullet()
        }
        let fire1 = SKAction.animate(with: fireTextures, timePerFrame: 0.2)
        let fire2 = SKAction.run { [weak self] in
            self?.texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            self?.updateState()
        }
        run(SKAction.sequence([fire1, bulletAction, fire2]), withKey: Self.actionFireKey)
    }

    /// Plays the 8-frame run-and-gun animation, spawning bullets at 4 cadence points along the stride.
    func moveAndAttack() {
        if action(forKey: Self.actionWalkAndFireKey) != nil {
            return
        }
        removeAllActions()
        shouldExitMoveAndAttack = false

        let bulletAction = SKAction.run { [weak self] in
            guard let self else { return }
            self.spawnBullet()
            if self.shouldExitMoveAndAttack {
                self.removeAction(forKey: Self.actionWalkAndFireKey)
                self.shouldExitMoveAndAttack = false
                self.updateState()
            }
        }

        let fw1 = SKAction.animate(with: [SKTexture(imageNamed: "stormSix_walkP_shoot_1")], timePerFrame: 0.2)
        let fw2 = SKAction.animate(
            with: (2...3).map { SKTexture(imageNamed: "stormSix_walkP_shoot_\($0)") }, timePerFrame: 0.2)
        let fw3 = SKAction.animate(
            with: (4...5).map { SKTexture(imageNamed: "stormSix_walkP_shoot_\($0)") }, timePerFrame: 0.2)
        let fw4 = SKAction.animate(
            with: (6...7).map { SKTexture(imageNamed: "stormSix_walkP_shoot_\($0)") }, timePerFrame: 0.2)
        let fw5 = SKAction.animate(with: [SKTexture(imageNamed: "stormSix_walkP_shoot_8")], timePerFrame: 0.2)
        let fw6 = SKAction.run { [weak self] in
            self?.updateState()
        }

        let seq = SKAction.sequence([
            fw1, bulletAction, fw2, bulletAction, fw3, bulletAction, fw4, bulletAction, fw5, fw6,
        ])
        run(seq, withKey: Self.actionWalkAndFireKey)
    }

    /// Applies an upward physics impulse, awards `+2` score, and plays the 6-frame jump animation.
    func jump() {
        if action(forKey: Self.actionJumpKey) != nil {
            return
        }
        removeAllActions()

        if let state {
            state.score += 2
        }

        guard let scene = self.scene as? GameScene else { return }
        let impulse = CGVector(dx: 0, dy: scene.size.height / 1.5)

        let startJump = (1...2).map { SKTexture(imageNamed: "stormSix_jumpingP_\($0)") }
        let midJump = [SKTexture(imageNamed: "stormSix_jumpingP_3")]
        let endJump = (4...6).map { SKTexture(imageNamed: "stormSix_jumpingP_\($0)") }

        let start = SKAction.animate(with: startJump, timePerFrame: 0.2)
        let mid = SKAction.animate(with: midJump, timePerFrame: 0.8)
        let end = SKAction.animate(with: endJump, timePerFrame: 0.2)
        let finish = SKAction.run { [weak self] in
            self?.texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            self?.updateState()
        }

        run(SKAction.sequence([start, mid, end, finish]), withKey: Self.actionJumpKey)
        physicsBody?.applyImpulse(impulse)
    }

    /// Plays the 5-frame death animation (`stormSix_death_1`–`stormSix_death_5`) and triggers ``GameScene/gameOver()``.
    func death() {
        guard let scene = self.scene as? GameScene else { return }
        removeAllActions()
        physicsBody?.isDynamic = true

        let deathTextures = (1...5).map { SKTexture(imageNamed: "stormSix_death_\($0)") }
        let anim = SKAction.animate(with: deathTextures, timePerFrame: 0.2)
        let completion = SKAction.run { [weak scene] in
            scene?.gameOver()
        }
        run(SKAction.sequence([anim, completion]), withKey: Self.actionDeathKey)
    }

    /// Synchronizes ``currentState`` back to `.standing` or `.idle` after an animation completes.
    private func updateState() {
        currentState = isStanding ? .standing : .idle
    }

    /// Removes any active ``Bullet`` nodes that have exited the visible scene bounds.
    private func trashBullets() {
        guard let sceneFrame = scene?.frame else { return }
        let offscreen = bullets.filter { !sceneFrame.contains($0.position) }
        for bullet in offscreen {
            bullet.removeFromParent()
            bullet.delegate?.removeBullet(bullet)
        }
    }

    /// Removes `bullet` from ``bullets``.
    func removeBullet(_ bullet: Bullet) {
        bullets.removeAll { $0 === bullet }
    }
}
