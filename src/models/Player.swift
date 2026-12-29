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
    /// `true` during the brief post-hit invulnerability window (i-frames).
    var isInvulnerable: Bool = false
    /// `true` when Storm Six has upgraded to the Rifle (`R`) weapon sprite set and double bullet damage.
    var hasRifle: Bool = false
    /// Remaining seconds of `.run` speed boost power-up.
    var speedBoostTimer: TimeInterval = 0
    /// Remaining seconds of `.jump` super-jump power-up.
    var jumpBoostTimer: TimeInterval = 0
    /// Remaining enemy hits absorbed by the `.defense` energy shield.
    var shieldHits: Int = 0
    /// Grace window after hitting a jump pad so variable-jump damping does not cut the boost short.
    var jumpPadGraceTimer: TimeInterval = 0
    /// Coyote-time grace window (seconds) allowing a jump shortly after walking off a ledge.
    private var coyoteTimer: TimeInterval = 0
    /// Jump-buffer window (seconds) remembering a jump press just before touching ground.
    private var jumpBufferTimer: TimeInterval = 0
    /// Brief knockback window (seconds) during which horizontal input does not override hit recoil.
    private var knockbackTimer: TimeInterval = 0
    /// Brief post-takeoff window (seconds) so landing detection does not cancel a jump on frame 1.
    private var jumpLaunchTimer: TimeInterval = 0
    /// Remaining seconds of `dodgeAttack` double-damage burst after a `closeCall` dodge.
    var dodgeAttackTimer: TimeInterval = 0
    /// Accumulator for `restoreHealth` badge passive HP regeneration.
    private var autoRegenAccumulator: TimeInterval = 0
    /// Tracks whether `lastStand` badge has already prevented a fatal hit this stage.
    var usedLastStandThisStage: Bool = false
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
    /// Checks pit-fall deaths, updates grounded/power-up timers, applies horizontal velocity from
    /// touch controls, transitions the 6-state FSM, and cleans up off-screen projectiles.
    func action() {
        guard let scene = self.scene as? GameScene else { return }

        // Only trigger a pit fall when Storm Six actually drops below the floor level (never when
        // launching high off a jump pad or climbing upper rooftop routes!).
        if position.y < scene.gridOrigin.y - scene.size.height * 0.45 {
            if let state, state.lives > 0 {
                state.lives -= 1
            }
            scene.handlePlayerDeathCompleted()
            return
        }

        let playerVelocityY = physicsBody?.velocity.dy ?? 0
        let dt = 1.0 / Double(kFrameRate)

        if speedBoostTimer > 0 { speedBoostTimer = max(0, speedBoostTimer - dt) }
        if jumpBoostTimer > 0 { jumpBoostTimer = max(0, jumpBoostTimer - dt) }
        if dodgeAttackTimer > 0 { dodgeAttackTimer = max(0, dodgeAttackTimer - dt) }
        if jumpPadGraceTimer > 0 { jumpPadGraceTimer = max(0, jumpPadGraceTimer - dt) }
        if jumpLaunchTimer > 0 { jumpLaunchTimer = max(0, jumpLaunchTimer - dt) }

        let badgeMods = BadgeModifiers.from()
        if badgeMods.hasAutoRegen, let state, state.health > 0, state.health < badgeMods.maxHealth {
            autoRegenAccumulator += dt
            if autoRegenAccumulator >= 3.0 {
                autoRegenAccumulator = 0
                state.health = min(badgeMods.maxHealth, state.health + 1)
            }
        }

        // Exact foot-sensor box cast in scene coordinates: detects static platforms, blocks,
        // crumbling bridges, AND SKAction-moved ferries — and NEVER triggers in mid-air at jump apex!
        let floorMask = PhysicsCategory.platform | PhysicsCategory.block | PhysicsCategory.fallingBridge
        var isTouchingFloorBelow = false
        var isOnMovingPlatform = false
        var isOnSlope = false
        var slopeRatio: CGFloat = 0
        if let parentNode = parent {
            let feetInScene = scene.convert(CGPoint(x: position.x, y: position.y - size.height * 0.50), from: parentNode)
            let probeW = (scene.size.width / 5.0) * 0.28
            let probeRect = CGRect(x: feetInScene.x - probeW * 0.5, y: feetInScene.y - 10, width: probeW, height: 12)
            scene.physicsWorld.enumerateBodies(in: probeRect) { body, stop in
                if (body.categoryBitMask & floorMask) != 0 {
                    isTouchingFloorBelow = true
                    if body.node?.name == Platform.movingPlatformName {
                        isOnMovingPlatform = true
                        stop.pointee = true
                    } else if body.node?.name == Platform.slopePlatformName {
                        isOnSlope = true
                        slopeRatio = (body.node?.userData?[Platform.slopeRatioKey] as? CGFloat) ?? 0
                    }
                }
            }
        }

        // On a lift or slope, vertical velocity tracks the surface grade, so allow grounding there
        // (otherwise jumping off a rising lift or climbing a ramp would flicker to airborne).
        if isTouchingFloorBelow && (abs(playerVelocityY) < 25.0 || isOnMovingPlatform || isOnSlope) && jumpLaunchTimer <= 0 {
            isStanding = true
            coyoteTimer = 0.12
            if currentState == .idle || currentState == .jumping {
                currentState = .standing
                removeAction(forKey: Self.actionJumpKey)
            }
        } else {
            isStanding = false
            coyoteTimer = max(0, coyoteTimer - dt)
            if currentState == .standing {
                currentState = .idle
            }
        }

        let isRightSelected = scene.rightButton.isSelected
        let isLeftSelected = scene.leftButton.isSelected
        let speedMultiplier: CGFloat = (speedBoostTimer > 0 ? 1.28 : 1.0) * badgeMods.moveSpeedMultiplier
        let moveSpeed = (scene.size.width / 5.0) * (18 * kFrameRate / 667) * speedMultiplier

        let windPush = scene.worldHazardController?.horizontalWindPush(isStanding: isStanding) ?? 0
        if knockbackTimer > 0 {
            physicsBody?.affectedByGravity = true
            knockbackTimer = max(0, knockbackTimer - dt)
        } else if isRightSelected && !isLeftSelected {
            xScale = 1.0
            physicsBody?.affectedByGravity = true
            if isOnSlope && jumpLaunchTimer <= 0 {
                let targetVy = moveSpeed * slopeRatio + (slopeRatio >= 0 ? 6.0 : -18.0)
                physicsBody?.velocity = CGVector(dx: moveSpeed + windPush, dy: targetVy)
            } else {
                physicsBody?.velocity = CGVector(dx: moveSpeed + windPush, dy: playerVelocityY)
            }
        } else if isLeftSelected && !isRightSelected {
            xScale = -1.0
            physicsBody?.affectedByGravity = true
            if isOnSlope && jumpLaunchTimer <= 0 {
                let dx = -moveSpeed
                let targetVy = dx * slopeRatio + (dx * slopeRatio >= 0 ? 6.0 : -18.0)
                physicsBody?.velocity = CGVector(dx: dx + windPush, dy: targetVy)
            } else {
                physicsBody?.velocity = CGVector(dx: -moveSpeed + windPush, dy: playerVelocityY)
            }
        } else if !isLeftSelected && !isRightSelected {
            if isOnSlope && jumpLaunchTimer <= 0 {
                // Prevent gravity drift when standing still on an incline or decline.
                physicsBody?.affectedByGravity = false
                physicsBody?.velocity = .zero
            } else {
                physicsBody?.affectedByGravity = true
                let currentDx = physicsBody?.velocity.dx ?? 0
                if isStanding, let iceDamping = scene.worldHazardController?.iceSlideDamping, abs(currentDx) > 8.0 {
                    physicsBody?.velocity = CGVector(dx: currentDx * iceDamping + windPush, dy: playerVelocityY)
                } else {
                    physicsBody?.velocity = CGVector(dx: windPush, dy: playerVelocityY)
                }
            }
        }

        let wantsToMove = isLeftSelected != isRightSelected
        let fire = scene.fireButton.isSelected
        let jumpPressed = scene.jumpButton.isSelected
        if jumpPressed {
            jumpBufferTimer = 0.14
        } else {
            jumpBufferTimer = max(0, jumpBufferTimer - dt)
        }
        let canJumpNow = isStanding || coyoteTimer > 0
        let shouldJump = jumpBufferTimer > 0 && canJumpNow

        // Always prioritize jump immediately from any grounded/coyote state so taps never get dropped.
        if shouldJump && currentState != .jumping {
            physicsBody?.affectedByGravity = true
            self.jump()
            currentState = .jumping
            trashBullets()
            return
        }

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
            }

        case .fireAndWalking:
            if !wantsToMove && fire {
                attack()
                currentState = .fire
            } else if wantsToMove && !fire {
                move()
                currentState = .walking
            } else if !wantsToMove && !fire {
                removeAction(forKey: Self.actionWalkAndFireKey)
                updateState()
                texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            }

        case .walking:
            if wantsToMove && fire {
                moveAndAttack()
                currentState = .fireAndWalking
            } else if !wantsToMove && fire {
                attack()
                currentState = .fire
            } else if wantsToMove && !fire && action(forKey: Self.actionWalkKey) == nil {
                move()
            } else if !wantsToMove && !fire {
                removeAction(forKey: Self.actionWalkKey)
                updateState()
                texture = SKTexture(imageNamed: "stormSix_standing_1.png")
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

    /// Removes only movement/combat/jump animations, preserving `"invulnerability"` blink timers.
    private func removeMovementActions() {
        removeAction(forKey: Self.actionWalkKey)
        removeAction(forKey: Self.actionFireKey)
        removeAction(forKey: Self.actionWalkAndFireKey)
        removeAction(forKey: Self.actionJumpKey)
    }

    /// Runs the walking animation (`stormSix_walkP_1..8` for pistol or `stormSix_walkR_1..7` for rifle).
    func move() {
        if action(forKey: Self.actionWalkKey) != nil {
            return
        }
        removeMovementActions()

        let walkTextures: [SKTexture] = hasRifle
            ? (1...7).map { SKTexture(imageNamed: "stormSix_walkR_\($0)") }
            : (1...8).map { SKTexture(imageNamed: "stormSix_walkP_\($0)") }
        let walk = SKAction.animate(with: walkTextures, timePerFrame: 0.2)
        let done = SKAction.run { [weak self] in
            self?.updateState()
        }
        run(SKAction.sequence([walk, done]), withKey: Self.actionWalkKey)
    }

    /// Instantiates a ``Bullet`` in front of Storm Six's weapon, adds it to the scene, and increments `shotsFired`.
    private func spawnBullet() {
        guard let parentNode = parent, let grandParent = parentNode.parent else { return }

        let badgeMods = BadgeModifiers.from()
        let baseDamage: Int32 = hasRifle ? 2 : 1
        let bulletDamage = badgeMods.scaledBulletDamage(base: baseDamage, dodgeAttackActive: dodgeAttackTimer > 0)
        let bullet = Bullet(
            name: "player_bullet",
            size: CGSize(width: size.height / 4, height: size.height / 6),
            isEnemyBullet: false,
            damage: bulletDamage
        )
        bullet.delegate = self
        bullet.xScale = xScale
        let contactMask = PhysicsCategory.platform | PhysicsCategory.enemy | PhysicsCategory.block
        bullet.physicsBody?.categoryBitMask = PhysicsCategory.bullet
        bullet.physicsBody?.collisionBitMask = 0
        bullet.physicsBody?.contactTestBitMask = contactMask

        let rawPoint = CGPoint(x: position.x + (xScale * size.width * 0.35), y: position.y - size.height * 0.06)
        let shootPoint = parentNode.convert(rawPoint, to: grandParent)

        if hasRifle {
            bullet.color = .cyan
            bullet.colorBlendFactor = 0.45
        }

        bullets.append(bullet)
        grandParent.addChild(bullet)
        bullet.shoot(at: shootPoint, direction: xScale >= 0 ? 1 : -1, speed: hasRifle ? 620 : 500)
        SoundEngine.shared.play(hasRifle ? .rifleShoot : .shoot)
        ParticleFX.spawnMuzzleFlash(in: parentNode, at: rawPoint, facing: xScale >= 0 ? 1 : -1, isRifle: hasRifle)

        if let state {
            state.shotsFired += 1
        }
        Task { @MainActor in _ = GameCenterManager.shared.record(shotsFired: 1) }
    }

    /// Plays the stationary firing animation and spawns a ``Bullet`` immediately on frame 1.
    func attack() {
        if action(forKey: Self.actionFireKey) != nil {
            return
        }
        removeMovementActions()

        let frameTime: TimeInterval = hasRifle ? 0.065 : 0.095
        let fireTextures = (1...2).map { SKTexture(imageNamed: "stormSix_standing_\($0)") }
        let bulletAction = SKAction.run { [weak self] in
            self?.spawnBullet()
        }
        let fire1 = SKAction.animate(with: fireTextures, timePerFrame: frameTime)
        let fire2 = SKAction.run { [weak self] in
            self?.texture = SKTexture(imageNamed: "stormSix_standing_1.png")
            self?.updateState()
        }
        run(SKAction.sequence([bulletAction, fire1, fire2]), withKey: Self.actionFireKey)
    }

    /// Plays the 8-frame run-and-gun animation, spawning bullets at 4 snappy cadence points along the stride.
    func moveAndAttack() {
        if action(forKey: Self.actionWalkAndFireKey) != nil {
            return
        }
        removeMovementActions()

        let bulletAction = SKAction.run { [weak self] in
            self?.spawnBullet()
        }

        let frameTime: TimeInterval = hasRifle ? 0.065 : 0.095
        let fw1 = SKAction.animate(with: [SKTexture(imageNamed: "stormSix_walkP_shoot_1")], timePerFrame: frameTime)
        let fw2 = SKAction.animate(
            with: (2...3).map { SKTexture(imageNamed: "stormSix_walkP_shoot_\($0)") }, timePerFrame: frameTime)
        let fw3 = SKAction.animate(
            with: (4...5).map { SKTexture(imageNamed: "stormSix_walkP_shoot_\($0)") }, timePerFrame: frameTime)
        let fw4 = SKAction.animate(
            with: (6...7).map { SKTexture(imageNamed: "stormSix_walkP_shoot_\($0)") }, timePerFrame: frameTime)
        let fw5 = SKAction.animate(with: [SKTexture(imageNamed: "stormSix_walkP_shoot_8")], timePerFrame: frameTime)
        let fw6 = SKAction.run { [weak self] in
            self?.updateState()
        }

        let seq = SKAction.sequence([
            bulletAction, fw1, fw2, bulletAction, fw3, bulletAction, fw4, bulletAction, fw5, fw6,
        ])
        run(seq, withKey: Self.actionWalkAndFireKey)
    }

    /// Applies an upward physics impulse, awards `+2` score, and plays the 6-frame jump animation.
    func jump() {
        if action(forKey: Self.actionJumpKey) != nil {
            return
        }
        removeMovementActions()
        coyoteTimer = 0
        jumpBufferTimer = 0
        jumpLaunchTimer = 0.14

        if let state {
            state.score += 2
        }

        guard let scene = self.scene as? GameScene else { return }
        // Reset residual downward velocity so coyote/buffered jumps always reach full height.
        if let v = physicsBody?.velocity, v.dy < 0 {
            physicsBody?.velocity = CGVector(dx: v.dx, dy: 0)
        }
        let badgeMods = BadgeModifiers.from()
        let jumpScale: CGFloat = (jumpBoostTimer > 0 ? 1.18 : 1.0) * badgeMods.jumpImpulseMultiplier
        let impulse = CGVector(dx: 0, dy: (scene.size.height / 1.12) * jumpScale)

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
        SoundEngine.shared.play(.jump)
    }

    /// Activates the glowing cyan energy shield absorbing `hits` incoming attacks.
    func activateShield(hits: Int = 2) {
        shieldHits = max(shieldHits, hits)
        if childNode(withName: "shieldAura") == nil {
            let radius = max(size.width, size.height) * 0.45
            let ring = SKShapeNode(circleOfRadius: radius)
            ring.name = "shieldAura"
            ring.strokeColor = .cyan
            ring.fillColor = UIColor.cyan.withAlphaComponent(0.14)
            ring.lineWidth = 2.5
            ring.zPosition = 4
            let pulse = SKAction.sequence([
                SKAction.fadeAlpha(to: 0.45, duration: 0.4),
                SKAction.fadeAlpha(to: 0.9, duration: 0.4),
            ])
            ring.run(SKAction.repeatForever(pulse))
            addChild(ring)
        }
    }

    /// Deducts `amount` from ``GameData/health`` (unless absorbed by ``shieldHits``), applies knockback
    /// and 1.0s invulnerability flash, and triggers ``death()`` if health reaches zero.
    /// - Parameters:
    ///   - amount: Damage points to deduct.
    ///   - sourceX: X coordinate of the hazard for knockback direction.
    func takeDamage(_ amount: Int32, fromX sourceX: CGFloat) {
        guard !isInvulnerable, action(forKey: Self.actionDeathKey) == nil else { return }

        if shieldHits > 0 {
            shieldHits -= 1
            if shieldHits == 0 {
                childNode(withName: "shieldAura")?.removeFromParent()
            }
            if let scene = self.scene as? GameScene {
                scene.showFloatingText("SHIELD!", at: position, color: .cyan)
            }
            isInvulnerable = true
            knockbackTimer = 0.14
            let knockDir: CGFloat = position.x >= sourceX ? 1 : -1
            physicsBody?.velocity = CGVector(dx: knockDir * size.width * 1.8, dy: size.height * 1.1)
            run(SKAction.sequence([
                SKAction.wait(forDuration: 0.5),
                SKAction.run { [weak self] in self?.isInvulnerable = false },
            ]), withKey: "invulnerability")
            return
        }

        let badgeMods = BadgeModifiers.from()
        let currentHealth = state?.health ?? 100

        // Close Call badge: chance to dodge incoming attacks at low HP (triggering Dodge Attack burst).
        if badgeMods.lowHealthDodgeChance > 0 && currentHealth <= 35 && Double.random(in: 0..<1) < badgeMods.lowHealthDodgeChance {
            isInvulnerable = true
            if badgeMods.hasDodgeAttack {
                dodgeAttackTimer = 3.0
            }
            if let scene = self.scene as? GameScene {
                scene.showFloatingText(badgeMods.hasDodgeAttack ? "DODGE + 2X ATK!" : "CLOSE CALL!", at: position, color: .yellow)
            }
            SoundEngine.shared.play(.coin)
            run(SKAction.sequence([
                SKAction.wait(forDuration: 0.5),
                SKAction.run { [weak self] in self?.isInvulnerable = false },
            ]), withKey: "invulnerability")
            return
        }

        let scaledAmount = badgeMods.scaledIncomingDamage(raw: amount)
        var remaining = max(0, currentHealth - scaledAmount)

        // Last Stand badge: survive one fatal hit per stage with 1 HP + brief invulnerability.
        if remaining <= 0 && badgeMods.hasLastStand && !usedLastStandThisStage {
            usedLastStandThisStage = true
            remaining = 1
            if let scene = self.scene as? GameScene {
                scene.showFloatingText("LAST STAND!", at: position, color: .yellow)
            }
        }

        state?.health = remaining

        if remaining <= 0 {
            if let state, state.lives > 0 {
                state.lives -= 1
            }
            death()
            return
        }

        isInvulnerable = true
        knockbackTimer = 0.18
        SoundEngine.shared.play(.hurt)
        let knockDir: CGFloat = position.x >= sourceX ? 1 : -1
        physicsBody?.velocity = CGVector(dx: knockDir * size.width * 2.2, dy: size.height * 1.4)

        let blink = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.1),
            SKAction.fadeAlpha(to: 1.0, duration: 0.1),
        ])
        let invulnSeq = SKAction.sequence([
            SKAction.repeat(blink, count: 5),
            SKAction.run { [weak self] in self?.isInvulnerable = false },
        ])
        run(invulnSeq, withKey: "invulnerability")
    }

    /// Plays the 5-frame death animation (`stormSix_death_1`–`stormSix_death_5`) and either respawns
    /// at the active checkpoint (if lives remain) or triggers ``GameScene/gameOver()``.
    func death() {
        guard action(forKey: Self.actionDeathKey) == nil,
              let scene = self.scene as? GameScene else { return }
        removeAllActions()
        alpha = 1.0
        isInvulnerable = false
        physicsBody?.isDynamic = true
        physicsBody?.velocity = .zero

        let deathTextures = (1...5).map { SKTexture(imageNamed: "stormSix_death_\($0)") }
        let anim = SKAction.animate(with: deathTextures, timePerFrame: 0.16)
        let completion = SKAction.run { [weak scene] in
            scene?.handlePlayerDeathCompleted()
        }
        run(SKAction.sequence([anim, completion]), withKey: Self.actionDeathKey)
    }

    /// Resets Storm Six at `spawnPoint` with full health and brief spawn invulnerability.
    func resetForRespawn(at spawnPoint: CGPoint) {
        removeAllActions()
        alpha = 1.0
        position = spawnPoint
        physicsBody?.velocity = .zero
        currentState = .standing
        texture = SKTexture(imageNamed: "stormSix_standing_1.png")

        isInvulnerable = true
        let blink = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.4, duration: 0.1),
            SKAction.fadeAlpha(to: 1.0, duration: 0.1),
        ])
        run(SKAction.sequence([
            SKAction.repeat(blink, count: 6),
            SKAction.run { [weak self] in self?.isInvulnerable = false },
        ]), withKey: "invulnerability")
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
