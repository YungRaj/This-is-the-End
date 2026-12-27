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

/// Finite-state-machine states for shippable SNES-style Enemy AI.
enum EnemyState: Int {
    /// Inactive / sleeping while far off-screen.
    case idle
    /// Walking back and forth along a platform, turning at ledges and walls.
    case patrol
    /// Advancing toward the player while respecting platform boundaries (or leaping gaps if `canJump`).
    case chase
    /// Brief visual wind-up before firing so the player can read and dodge attacks.
    case telegraph
    /// Defending / holding position.
    case defend
    /// Executing a ranged attack and spawning a projectile.
    case attack
    /// Post-attack recovery window giving the player an opening to counter-attack.
    case recover
    /// Brief hit-stun + knockback after taking bullet damage.
    case stunned
    /// Playing the explosion death sequence.
    case dead
}

/// Static data-driven specification for an ``EnemyKind``, modeled after SNES sprite behavior tables.
struct EnemySpec {
    let kind: EnemyKind
    let enemyType: EnemyType
    let maxHealth: Int32
    let attackPower: Int32
    let scoreValue: Int32
    let moveSpeedTilesPerSec: CGFloat
    let chaseSpeedMultiplier: CGFloat
    let aggroRangeTiles: CGFloat
    let preferredRangeTiles: CGFloat
    let telegraphDuration: TimeInterval
    let attackCooldown: TimeInterval
    let knockbackResistance: CGFloat
    let canJumpGaps: Bool
    /// Direction the raw PNG artwork faces by default (`-1` = left-facing art, `+1` = right-facing art).
    let artDefaultFacing: CGFloat
    let standTexture: String
    let walkTextures: [String]
    let walkFireTextures: [String]
    let fireTextures: [String]
    let projectileTexture: String
    let projectileSpeed: CGFloat

    /// Returns the static table entry for `kind`.
    static func spec(for kind: EnemyKind) -> EnemySpec {
        switch kind {
        case .taserBot:
            return EnemySpec(
                kind: .taserBot,
                enemyType: .robot,
                maxHealth: 2,
                attackPower: 20,
                scoreValue: 100,
                moveSpeedTilesPerSec: 1.3,
                chaseSpeedMultiplier: 1.25,
                aggroRangeTiles: 5.0,
                preferredRangeTiles: 2.5,
                telegraphDuration: 0.25,
                attackCooldown: 1.6,
                knockbackResistance: 0.3,
                canJumpGaps: false,
                artDefaultFacing: -1,
                standTexture: "taserBot_stand.png",
                walkTextures: ["taserBot_walk_1.png", "taserBot_walk_2.png"],
                walkFireTextures: ["taserBot_walk_fire_1.png", "taserBot_walk_fire_2.png"],
                fireTextures: ["taserBot_idle.png", "taserBot_idle_fire.png"],
                projectileTexture: "taserBot_projectile",
                projectileSpeed: 320
            )
        case .missileBot:
            return EnemySpec(
                kind: .missileBot,
                enemyType: .robot,
                maxHealth: 3,
                attackPower: 30,
                scoreValue: 200,
                moveSpeedTilesPerSec: 0.85,
                chaseSpeedMultiplier: 0.9,
                aggroRangeTiles: 6.5,
                preferredRangeTiles: 4.5,
                telegraphDuration: 0.45,
                attackCooldown: 2.4,
                knockbackResistance: 0.85,
                canJumpGaps: false,
                artDefaultFacing: -1,
                standTexture: "missileBot_stand.png",
                walkTextures: ["missileBot_walk_1.png", "missileBot_walk_2.png"],
                walkFireTextures: [
                    "missileBot_walk_fire1.png",
                    "missileBot_walk_fire2.png",
                    "missileBot_walk_fire3.png",
                    "missileBot_walk_fire4.png",
                    "missileBot_walk_fire5.png",
                ],
                fireTextures: [
                    "missileBot_Idle_fire1.png",
                    "missileBot_Idle_fire2.png",
                    "missileBot_Idle_fire3.png",
                    "missileBot_Idle_fire4.png",
                    "missileBot_Idle_fire5.png",
                ],
                projectileTexture: "missileBot_missile",
                projectileSpeed: 230
            )
        case .alienA:
            return EnemySpec(
                kind: .alienA,
                enemyType: .alien,
                maxHealth: 2,
                attackPower: 20,
                scoreValue: 150,
                moveSpeedTilesPerSec: 1.75,
                chaseSpeedMultiplier: 1.35,
                aggroRangeTiles: 5.5,
                preferredRangeTiles: 2.0,
                telegraphDuration: 0.22,
                attackCooldown: 1.9,
                knockbackResistance: 0.15,
                canJumpGaps: true,
                artDefaultFacing: -1,
                standTexture: "alienA_ready.png",
                walkTextures: ["alienA_ready.png", "alienA_walk.png"],
                walkFireTextures: ["alienA_walk.png", "alienA_attack.png"],
                fireTextures: ["alienA_ready.png", "alienA_attack.png"],
                projectileTexture: "alienA_projectile",
                projectileSpeed: 280
            )
        case .bossV:
            return EnemySpec(
                kind: .bossV,
                enemyType: .cyborg,
                maxHealth: 10,
                attackPower: 25,
                scoreValue: 1000,
                moveSpeedTilesPerSec: 1.5,
                chaseSpeedMultiplier: 1.3,
                aggroRangeTiles: 7.0,
                preferredRangeTiles: 3.0,
                telegraphDuration: 0.35,
                attackCooldown: 1.5,
                knockbackResistance: 0.75,
                canJumpGaps: true,
                artDefaultFacing: -1,
                standTexture: "v_stand.png",
                walkTextures: ["v_stand.png", "v_cigar.png"],
                walkFireTextures: ["v_stand.png", "v_cigar.png"],
                fireTextures: ["v_cigar.png", "v_stand.png"],
                projectileTexture: "missileBot_missile",
                projectileSpeed: 290
            )
        }
    }
}

/// An enemy character sprite node (`taserBot`, `missileBot`, `alienA`) driven by a shippable
/// SNES-style finite state machine (`patrol`, `chase`, `telegraph`, `attack`, `recover`, `stunned`, `dead`),
/// `O(1)` ``TileGrid`` ledge/wall/gap detection, line-of-sight checks, hit-stun feedback, and a compact HP bar.
class Enemy: SKSpriteNode, MovingObject {
    private static let walkActionKey = "enemyWalk"
    private static let fireActionKey = "enemyFire"

    /// Static specification defining stats, animations, and attack behavior.
    let spec: EnemySpec
    /// Archetype of this enemy.
    var enemyType: EnemyType
    /// Current AI state.
    var state: EnemyState = .patrol
    /// Remaining hit points.
    var health: Int32
    /// Damage dealt to the player on contact or projectile hit.
    var attackPower: Int32
    /// Facing direction: `-1` (left) or `+1` (right).
    var facing: CGFloat = -1
    /// Remaining cooldown seconds before the next ranged attack.
    var attackTimer: TimeInterval = 0.7
    /// Timer driving timed states (`telegraph`, `recover`, `stunned`).
    var stateTimer: TimeInterval = 0
    /// Cooldown preventing rapid repeated jumps for `canJump` enemies.
    private var jumpCooldown: TimeInterval = 0
    /// Cooldown preventing rapid left/right flip-flopping at edges or range boundaries.
    private var turnCooldown: TimeInterval = 0
    /// `true` once Boss V drops to 50% HP, unlocking faster movement and 2-shot missile salvos.
    private var isEnraged: Bool = false
    /// Compact health bar shown above damaged multi-HP enemies.
    private var healthBarBackground: SKSpriteNode?
    private var healthBarFill: SKSpriteNode?

    /// Whether this enemy is permitted to patrol/chase horizontally.
    var canMove: Bool = true
    /// Whether this enemy is permitted to fire projectiles.
    var canAttack: Bool = true
    /// Whether this enemy is permitted to jump across gaps.
    var canJump: Bool

    /// Initializes an enemy from its data-driven ``EnemyKind`` specification.
    /// - Parameters:
    ///   - kind: Enemy archetype (`taserBot`, `missileBot`, `alienA`).
    ///   - size: Desired sprite dimensions in scene points.
    init(kind: EnemyKind, size: CGSize) {
        let spec = EnemySpec.spec(for: kind)
        self.spec = spec
        self.enemyType = spec.enemyType
        self.health = spec.maxHealth
        self.attackPower = spec.attackPower
        self.canJump = spec.canJumpGaps

        let texture = SKTexture(imageNamed: spec.standTexture)
        texture.filteringMode = .nearest
        super.init(texture: texture, color: .clear, size: size)
        self.name = kind.rawValue

        let body = makeChamferedPhysicsBody(size: CGSize(width: size.width * 0.65, height: size.height * 0.85))
        body.allowsRotation = false
        body.friction = 0.0
        body.restitution = 0.0
        body.mass = 3.0
        body.categoryBitMask = PhysicsCategory.enemy
        body.collisionBitMask = PhysicsCategory.platform | PhysicsCategory.block | PhysicsCategory.player
        body.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.bullet
        self.physicsBody = body
        applyFacingScale()
    }

    /// Sets `xScale` so the sprite visually faces ``facing``, accounting for ``EnemySpec/artDefaultFacing``.
    private func applyFacingScale() {
        xScale = facing * spec.artDefaultFacing
        healthBarBackground?.xScale = xScale
    }

    /// Legacy initializer preserving compatibility with explicit name/type instantiation.
    convenience init(name: String, size: CGSize, type: EnemyType) {
        let kind = EnemyKind(rawValue: name) ?? .taserBot
        self.init(kind: kind, size: size)
        self.enemyType = type
    }

    required init?(coder aDecoder: NSCoder) {
        self.spec = EnemySpec.spec(for: .taserBot)
        self.enemyType = .robot
        self.health = 2
        self.attackPower = 20
        self.canJump = false
        super.init(coder: aDecoder)
    }

    /// Per-frame hook conforming to ``MovingObject``.
    func action() {}

    /// Advances the enemy AI FSM (`idle` / `patrol` / `chase` / `telegraph` / `attack` / `recover` / `stunned`).
    /// - Parameters:
    ///   - dt: Elapsed frame delta time in seconds.
    ///   - player: Active ``Player`` target.
    ///   - grid: Level ``TileGrid`` for `O(1)` solid-tile, ledge, gap, and line-of-sight queries.
    ///   - tileSize: Dimensions of one tile in scene points.
    ///   - gridOrigin: Bottom-left origin of tile `(0, 0)` in `level` coordinates.
    func updateAI(
        dt: TimeInterval,
        player: Player,
        grid: TileGrid,
        tileSize: CGSize,
        gridOrigin: CGPoint
    ) {
        guard state != .dead, dt > 0 else { return }

        attackTimer = max(0, attackTimer - dt)
        jumpCooldown = max(0, jumpCooldown - dt)
        turnCooldown = max(0, turnCooldown - dt)

        let dx = player.position.x - position.x
        let absDx = abs(dx)
        let dy = abs(player.position.y - position.y)

        // Sleep when far off-screen (> 1.35 screens away) so off-screen enemies never snipe the player.
        let sleepDistance = tileSize.width * 8.1
        if absDx > sleepDistance {
            state = .idle
            physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
            removeAction(forKey: Self.walkActionKey)
            return
        } else if state == .idle {
            state = .patrol
        }

        // Handle timed states: stunned, telegraph, recover.
        if state == .stunned {
            stateTimer -= dt
            if stateTimer <= 0 {
                state = .patrol
            }
            return
        }

        if state == .telegraph {
            facing = dx >= 0 ? 1 : -1
            applyFacingScale()
            physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
            stateTimer -= dt
            if stateTimer <= 0 {
                state = .attack
                attackTimer = spec.attackCooldown
                fireProjectile()
            }
            return
        }

        if state == .recover {
            stateTimer -= dt
            if stateTimer <= 0 {
                state = .patrol
            }
            return
        }

        let currentCol = Int(floor((position.x - gridOrigin.x) / tileSize.width))
        // Physics body bottom sits at position.y - size.height * 0.425; offset upward by 0.25 * tileHeight
        // so currentRow is always the open row the enemy stands in (e.g. row 1 on top of row 0 platform).
        let bodyBottomY = position.y - size.height * 0.425
        let currentRow = max(1, Int(floor((bodyBottomY + tileSize.height * 0.25 - gridOrigin.y) / tileSize.height)))
        let playerCol = Int(floor((player.position.x - gridOrigin.x) / tileSize.width))

        let aggroDist = spec.aggroRangeTiles * tileSize.width
        let preferredDist = spec.preferredRangeTiles * tileSize.width
        let inElevationBand = dy <= tileSize.height * 3.5
        let hasLOS = inElevationBand && grid.hasHorizontalLineOfSight(fromCol: currentCol, toCol: playerCol, row: currentRow)

        // Enter telegraph -> attack when player is in aggro range with unobstructed line of sight.
        if canAttack && absDx <= aggroDist && hasLOS && attackTimer <= 0 {
            facing = dx >= 0 ? 1 : -1
            applyFacingScale()
            state = .telegraph
            stateTimer = spec.telegraphDuration
            removeAction(forKey: Self.walkActionKey)
            physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
            // Subtle amber telegraph flash so the player can read incoming shots.
            let telegraphFlash = SKAction.sequence([
                SKAction.colorize(with: .yellow, colorBlendFactor: 0.45, duration: spec.telegraphDuration * 0.5),
                SKAction.colorize(withColorBlendFactor: 0.0, duration: spec.telegraphDuration * 0.5),
            ])
            run(telegraphFlash)
            return
        }

        guard canMove else { return }

        // Hold position cleanly when already inside preferred firing range with LOS.
        if absDx <= preferredDist && inElevationBand {
            facing = dx >= 0 ? 1 : -1
            applyFacingScale()
            physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
            removeAction(forKey: Self.walkActionKey)
            return
        }

        // Decide between chasing the player vs. normal patrolling (with hysteresis).
        let shouldChase = absDx <= aggroDist && absDx > preferredDist + tileSize.width * 0.25 && inElevationBand
        if shouldChase {
            state = .chase
            let desiredFacing: CGFloat = dx >= 0 ? 1 : -1
            if desiredFacing != facing && turnCooldown <= 0 {
                facing = desiredFacing
                turnCooldown = 0.2
            }
        } else {
            state = .patrol
        }

        let dirInt = facing > 0 ? 1 : -1
        let lookAheadCol = currentCol + dirInt
        let hitWall = grid.isSolid(col: lookAheadCol, row: currentRow)
        let hasFloorAhead = grid.isSolid(col: lookAheadCol, row: currentRow - 1)
        let isGrounded = abs(physicsBody?.velocity.dy ?? 0) < 5.0

        if !hasFloorAhead {
            // Jumper archetypes (alienA) leap across 1-2 tile gaps while chasing.
            if canJump && state == .chase && isGrounded && jumpCooldown <= 0
                && grid.canJumpGap(fromCol: currentCol, row: currentRow, direction: dirInt) {
                jumpCooldown = 1.0
                physicsBody?.applyImpulse(CGVector(dx: facing * tileSize.width * 0.9, dy: tileSize.height * 10.5))
            } else if state == .chase {
                // Stop safely at the ledge while watching the player.
                applyFacingScale()
                physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
                removeAction(forKey: Self.walkActionKey)
                return
            } else if turnCooldown <= 0 {
                facing = -facing
                turnCooldown = 0.25
            }
        } else if hitWall {
            if state == .chase {
                physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
                removeAction(forKey: Self.walkActionKey)
                return
            } else if turnCooldown <= 0 {
                facing = -facing
                turnCooldown = 0.25
            }
        }

        applyFacingScale()
        let speedMultiplier: CGFloat = (state == .chase) ? spec.chaseSpeedMultiplier : 1.0
        let speed = spec.moveSpeedTilesPerSec * speedMultiplier * tileSize.width
        physicsBody?.velocity = CGVector(dx: facing * speed, dy: physicsBody?.velocity.dy ?? 0)
        ensureWalkAnimation()
    }

    /// Starts the repeating walk cycle if not currently running or firing.
    private func ensureWalkAnimation() {
        guard action(forKey: Self.walkActionKey) == nil,
              action(forKey: Self.fireActionKey) == nil else { return }
        let textures = spec.walkTextures.map { name -> SKTexture in
            let tex = SKTexture(imageNamed: name)
            tex.filteringMode = .nearest
            return tex
        }
        let loop = SKAction.repeatForever(SKAction.animate(with: textures, timePerFrame: 0.22))
        run(loop, withKey: Self.walkActionKey)
    }

    /// Plays the enemy's firing animation, launches an enemy ``Bullet`` toward ``facing``, and enters `.recover`.
    private func fireProjectile() {
        removeAction(forKey: Self.walkActionKey)
        physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)

        let fireTextures = spec.fireTextures.map { name -> SKTexture in
            let tex = SKTexture(imageNamed: name)
            tex.filteringMode = .nearest
            return tex
        }
        let anim = SKAction.animate(with: fireTextures, timePerFrame: 0.1)
        let spawn = SKAction.run { [weak self] in
            guard let self, self.state != .dead else { return }
            self.spawnEnemyBullet()
            if self.isEnraged {
                // Boss V Phase 2: fires a second staggered missile in the salvo!
                self.run(SKAction.sequence([
                    SKAction.wait(forDuration: 0.22),
                    SKAction.run { [weak self] in
                        guard let self, self.state != .dead else { return }
                        self.spawnEnemyBullet()
                    },
                ]))
            }
            self.attackTimer = self.isEnraged ? self.spec.attackCooldown * 0.7 : self.spec.attackCooldown
            self.state = .recover
            self.stateTimer = self.isEnraged ? 0.25 : 0.35
        }
        run(SKAction.sequence([anim, spawn]), withKey: Self.fireActionKey)
    }

    /// Instantiates and launches an enemy projectile into the owning ``GameScene``, registering it for cleanup.
    private func spawnEnemyBullet() {
        guard state != .dead,
              let gameScene = scene as? GameScene,
              let parentNode = parent else { return }

        let bulletSize = CGSize(width: size.height * 0.38, height: size.height * 0.22)
        let bullet = Bullet(
            name: spec.projectileTexture,
            size: bulletSize,
            isEnemyBullet: true,
            damage: attackPower
        )
        bullet.texture?.filteringMode = .nearest
        bullet.delegate = gameScene
        // Enemy projectile art is also drawn facing left by default (-1).
        bullet.xScale = facing * spec.artDefaultFacing
        bullet.physicsBody?.categoryBitMask = PhysicsCategory.enemyBullet
        bullet.physicsBody?.collisionBitMask = 0
        bullet.physicsBody?.contactTestBitMask = PhysicsCategory.platform | PhysicsCategory.block | PhysicsCategory.player

        let localSpawn = CGPoint(x: position.x + facing * (size.width * 0.48), y: position.y)
        let sceneSpawn = parentNode.convert(localSpawn, to: gameScene)
        gameScene.registerEnemyBullet(bullet)
        bullet.shoot(at: sceneSpawn, direction: facing, speed: spec.projectileSpeed)
    }

    /// Updates or creates the compact pixel HP bar above damaged multi-HP enemies.
    private func updateHealthBar() {
        guard spec.maxHealth > 1, health > 0 else {
            healthBarBackground?.removeFromParent()
            healthBarBackground = nil
            healthBarFill = nil
            return
        }

        let barWidth = size.width * 0.65
        let barHeight: CGFloat = max(4, size.height * 0.08)

        if healthBarBackground == nil {
            let bg = SKSpriteNode(color: UIColor(white: 0.1, alpha: 0.85), size: CGSize(width: barWidth + 2, height: barHeight + 2))
            bg.position = CGPoint(x: 0, y: size.height * 0.58)
            bg.zPosition = 5
            let fill = SKSpriteNode(color: .green, size: CGSize(width: barWidth, height: barHeight))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: -barWidth / 2, y: 0)
            bg.addChild(fill)
            addChild(bg)
            healthBarBackground = bg
            healthBarFill = fill
        }

        let ratio = max(0, min(1, CGFloat(health) / CGFloat(spec.maxHealth)))
        healthBarFill?.size.width = barWidth * ratio
        healthBarFill?.color = ratio > 0.5 ? .green : (ratio > 0.25 ? .yellow : .red)
    }

    /// Applies `amount` damage to the enemy, flashes white, applies knockback/hit-stun, updates its HP bar,
    /// and triggers ``death()`` if HP reaches zero.
    /// - Parameters:
    ///   - amount: Damage points to deduct.
    ///   - fromX: Optional horizontal source coordinate for knockback direction.
    /// - Returns: `true` if this hit killed the enemy; otherwise `false`.
    @discardableResult
    func takeDamage(_ amount: Int32, fromX: CGFloat? = nil) -> Bool {
        guard state != .dead else { return false }
        health -= amount
        if health <= 0 {
            death()
            return true
        }

        updateHealthBar()
        SoundEngine.shared.play(.enemyHit)

        // Boss V enters Enraged Phase 2 at 50% HP!
        if spec.kind == .bossV && !isEnraged && health <= spec.maxHealth / 2 {
            isEnraged = true
            if let gameScene = scene as? GameScene {
                gameScene.showFloatingText("BOSS ENRAGED!", at: position, color: .red)
                gameScene.shakeCamera(intensity: 8)
            }
            run(SKAction.colorize(with: .red, colorBlendFactor: 0.3, duration: 0.2))
        }

        // Hit-stun + knockback scaled by archetype knockbackResistance.
        state = .stunned
        stateTimer = 0.15
        removeAction(forKey: Self.walkActionKey)
        if let fromX {
            let pushDir: CGFloat = position.x >= fromX ? 1 : -1
            let impulseScale = (1.0 - spec.knockbackResistance) * size.width * 0.35
            physicsBody?.applyImpulse(CGVector(dx: pushDir * impulseScale, dy: 0))
        }

        let flash = SKAction.sequence([
            SKAction.colorize(with: .white, colorBlendFactor: 0.85, duration: 0.06),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.08),
        ])
        run(flash)
        return false
    }

    /// Plays the 6-frame explosion animation, disables physics safely (no ghost box), and removes the enemy.
    func death() {
        guard state != .dead else { return }
        state = .dead
        removeAllActions()
        healthBarBackground?.removeFromParent()
        healthBarBackground = nil
        healthBarFill = nil
        disablePhysicsSafely(on: self)
        SoundEngine.shared.play(.explosion)
        if let gameScene = scene as? GameScene {
            ParticleFX.spawnExplosionSparks(in: gameScene.level, at: position, isBoss: spec.kind == .bossV)
        }

        let deathTextures = (1...6).map { SKTexture(imageNamed: "explosion_\($0)") }
        size = CGSize(width: size.width, height: size.width)

        let anim = SKAction.animate(with: deathTextures, timePerFrame: 0.14)
        run(SKAction.sequence([anim, SKAction.removeFromParent()]))
    }
}
