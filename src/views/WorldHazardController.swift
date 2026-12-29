//
//  WorldHazardController.swift
//  This is the End
//

import SpriteKit

/// World-specific environmental hazard archetype active during gameplay.
enum WorldHazardKind: Equatable {
    case none
    /// World 2 (Frozen Peaks): low-friction ice slide momentum on horizontal stops.
    case slipperyIce
    /// World 3 (Desert): periodic right-to-left sandstorm gusts pushing the player.
    case sandstormWind
    /// World 5 (Mars Volcano): telegraphed volcanic magma geysers erupting from below.
    case magmaGeysers
    /// World 6 (Orbital Station): telegraphed horizontal security laser sweeps.
    case laserSweeps
    /// World 7 (The Moon): telegraphed low-gravity meteor strikes.
    case meteorShower

    static func forWorld(_ world: Int) -> WorldHazardKind {
        switch world {
        case 2: return .slipperyIce
        case 3: return .sandstormWind
        case 5: return .magmaGeysers
        case 6: return .laserSweeps
        case 7: return .meteorShower
        default: return .none
        }
    }
}

/// Autopilot evasion recommendation for active world hazards on safe static ground.
enum HazardAvoidanceAction: Equatable {
    case none
    /// Hold position briefly on safe static ground while a geyser or meteor clears ahead.
    case wait
    /// Jump over a low horizontal laser sweep.
    case jump
}

/// Snapshot of an active telegraphed or live world hazard for autopilot evasion queries.
struct ActiveWorldHazard {
    let kind: WorldHazardKind
    let x: CGFloat
    let y: CGFloat
    let expiresAt: TimeInterval
    weak var node: SKNode?
}

/// Drives world-specific environmental mechanics (sandstorm gusts, magma geysers, orbital
/// laser sweeps, and lunar meteors) using animated 16-bit sprite textures, fair spawn rules,
/// and difficulty-scaled damage.
final class WorldHazardController {
    let world: Int
    let kind: WorldHazardKind

    private var elapsed: TimeInterval = 0
    private var nextEventTime: TimeInterval = 3.8
    private(set) var isWindGustActive: Bool = false
    private var windEndTime: TimeInterval = 0
    private(set) var activeHazards: [ActiveWorldHazard] = []

    init(world: Int) {
        self.world = world
        self.kind = WorldHazardKind.forWorld(world)
    }

    /// Horizontal wind velocity push (`pts/sec`) currently exerted on Storm Six (World 3 sandstorms).
    func horizontalWindPush(isStanding: Bool) -> CGFloat {
        guard kind == .sandstormWind, isWindGustActive else { return 0 }
        return isStanding ? -18.0 : -40.0
    }

    /// Ice deceleration factor when releasing Left/Right on World 2 (`nil` on non-ice worlds).
    var iceSlideDamping: CGFloat? {
        kind == .slipperyIce ? 0.87 : nil
    }

    /// Advances world-specific timers and spawns telegraphed hazards in `scene`.
    func update(dt: TimeInterval, in scene: GameScene, player: Player) {
        guard kind != .none, kind != .slipperyIce else { return }
        elapsed += dt
        activeHazards.removeAll { $0.expiresAt <= elapsed }

        switch kind {
        case .sandstormWind:
            updateSandstorm(in: scene)
        case .magmaGeysers:
            if elapsed >= nextEventTime {
                nextEventTime = elapsed + 4.8
                if !isPlayerOnUnstableSupport(in: scene, player: player) {
                    spawnMagmaGeyser(in: scene, near: player)
                }
            }
        case .laserSweeps:
            if elapsed >= nextEventTime {
                nextEventTime = elapsed + 5.2
                if !isPlayerOnUnstableSupport(in: scene, player: player) {
                    spawnLaserSweep(in: scene, near: player)
                }
            }
        case .meteorShower:
            if elapsed >= nextEventTime {
                nextEventTime = elapsed + 3.8
                if !isPlayerOnUnstableSupport(in: scene, player: player) {
                    spawnMeteor(in: scene, near: player)
                }
            }
        case .none, .slipperyIce:
            break
        }
    }

    /// Returns `true` if `col` lies on or adjacent to a crumbling bridge (`F`) or moving ferry (`M`),
    /// preventing unavoidable "checkmate" hazard spawns during mandatory platform crossings.
    static func isUnstableColumn(_ col: Int, in levelData: GameLevel) -> Bool {
        if levelData.fallingBridges.contains(where: { col >= $0.col - 1 && col <= $0.col + $0.length }) {
            return true
        }
        if levelData.movingPlatforms.contains(where: {
            let minC = $0.col - 1
            let maxC = $0.col + $0.length + Int(ceil(max(0, $0.dxTiles))) + 1
            return col >= minC && col <= maxC
        }) {
            return true
        }
        return false
    }

    private func isPlayerOnUnstableSupport(in scene: GameScene, player: Player) -> Bool {
        guard let levelData = scene.levelData else { return false }
        let col = Int(floor((player.position.x - scene.gridOrigin.x) / max(1, scene.tileSize.width)))
        return Self.isUnstableColumn(col, in: levelData)
    }

    /// Registers an active hazard (exposed internally for unit testing).
    func registerActiveHazard(kind: WorldHazardKind, x: CGFloat, y: CGFloat, duration: TimeInterval, node: SKNode? = nil) {
        activeHazards.append(ActiveWorldHazard(kind: kind, x: x, y: y, expiresAt: elapsed + duration, node: node))
    }

    /// Survival-priority hazard avoidance query for autopilot:
    /// **Never** overrides fatal-pit escapes (`isOnSafeStaticGround == false` always returns `.none`).
    func recommendedAvoidance(
        playerPos: CGPoint,
        isOnSafeStaticGround: Bool,
        tileWidth: CGFloat,
        playerHeight: CGFloat
    ) -> HazardAvoidanceAction {
        guard isOnSafeStaticGround else { return .none }

        for hazard in activeHazards where hazard.expiresAt > elapsed {
            let hx = hazard.node?.position.x ?? hazard.x
            let hy = hazard.node?.position.y ?? hazard.y
            let dx = hx - playerPos.x

            switch hazard.kind {
            case .magmaGeysers:
                if dx > tileWidth * 0.35 && dx < tileWidth * 2.2 {
                    return .wait
                }
            case .laserSweeps:
                // Jump over low/body-height beams; stay grounded and walk under high beams.
                let dy = hy - playerPos.y
                if dy >= -playerHeight * 0.55 && dy <= playerHeight * 0.22 {
                    return .jump
                }
            case .meteorShower:
                let dy = hy - playerPos.y
                if dx > 0 && dx < tileWidth * 2.2 && dy > 0 && dy < playerHeight * 3.8 {
                    return .wait
                }
            default:
                break
            }
        }
        return .none
    }

    private static func pixelTexture(_ name: String) -> SKTexture {
        let tex = SKTexture(imageNamed: name)
        tex.filteringMode = .nearest
        return tex
    }

    // MARK: - World 3: Sandstorm Wind Gusts

    private func updateSandstorm(in scene: GameScene) {
        if isWindGustActive {
            if elapsed >= windEndTime {
                isWindGustActive = false
                nextEventTime = elapsed + 6.2
            } else if Int(elapsed * 60) % 4 == 0 {
                spawnDustStreak(in: scene)
            }
        } else if elapsed >= nextEventTime {
            isWindGustActive = true
            windEndTime = elapsed + 2.6
            scene.showFloatingText(
                "SANDSTORM!",
                at: CGPoint(x: scene.player.position.x, y: scene.player.position.y + scene.size.height * 0.22),
                color: .orange
            )
        }
    }

    private func spawnDustStreak(in scene: GameScene) {
        let isRibbon = Bool.random()
        let color = isRibbon
            ? UIColor(red: 0.98, green: 0.78, blue: 0.42, alpha: 0.55)
            : UIColor(red: 0.90, green: 0.62, blue: 0.28, alpha: 0.75)
        let size = isRibbon
            ? CGSize(width: CGFloat.random(in: 28...64), height: 2.5)
            : CGSize(width: 4, height: 4)
        let streak = SKSpriteNode(color: color, size: size)
        let yOffset = CGFloat.random(in: -scene.size.height * 0.38...scene.size.height * 0.35)
        streak.position = CGPoint(x: scene.player.position.x + scene.size.width * 0.55, y: scene.player.position.y + yOffset)
        streak.zPosition = 12
        scene.level.addChild(streak)
        let move = SKAction.moveBy(x: -scene.size.width * 1.25, y: CGFloat.random(in: -22...(-6)), duration: isRibbon ? 0.48 : 0.62)
        streak.run(SKAction.sequence([move, SKAction.removeFromParent()]))
    }

    // MARK: - World 5: 16-Bit Animated Magma Geyser (`magma_geyser_1..4.png`)

    private func spawnMagmaGeyser(in scene: GameScene, near player: Player) {
        let x = player.position.x + scene.size.width * CGFloat.random(in: 0.14...0.34)
        if let levelData = scene.levelData {
            let targetCol = Int(floor((x - scene.gridOrigin.x) / max(1, scene.tileSize.width)))
            if Self.isUnstableColumn(targetCol, in: levelData) { return }
        }
        let baseY = scene.gridOrigin.y + scene.tileSize.height * 0.85

        let frames = (1...4).map { Self.pixelTexture("magma_geyser_\($0)") }
        let texSize = frames[0].size()
        let spriteH = scene.size.height * 0.56
        let spriteW = spriteH * (texSize.width / max(1, texSize.height))

        let geyser = SKSpriteNode(texture: frames[0], size: CGSize(width: spriteW, height: spriteH))
        geyser.anchorPoint = CGPoint(x: 0.5, y: 0.0)
        geyser.position = CGPoint(x: x, y: baseY)
        geyser.zPosition = 6
        scene.level.addChild(geyser)
        registerActiveHazard(kind: .magmaGeysers, x: x, y: baseY, duration: 1.85, node: geyser)

        // Frame 1 bubbling vent telegraph (0.65s, non-damaging)
        let warnPulse = SKAction.repeat(SKAction.sequence([
            SKAction.scaleY(to: 1.08, duration: 0.11),
            SKAction.scaleY(to: 0.94, duration: 0.11),
        ]), count: 3)

        let erupt = SKAction.run { [weak geyser] in
            guard let geyser else { return }
            geyser.name = "worldHazard"
            let bodyW = spriteW * 0.44
            let bodyH = spriteH * 0.82
            let body = SKPhysicsBody(rectangleOf: CGSize(width: bodyW, height: bodyH), center: CGPoint(x: 0, y: bodyH * 0.5))
            body.categoryBitMask = PhysicsCategory.hazard
            body.collisionBitMask = 0
            body.contactTestBitMask = PhysicsCategory.player
            body.isDynamic = false
            geyser.physicsBody = body
            SoundEngine.shared.play(.crumble)
        }

        let roarCycle = SKAction.repeat(
            SKAction.animate(with: [frames[1], frames[2], frames[3], frames[2]], timePerFrame: 0.09),
            count: 3
        )

        let subside = SKAction.run { [weak geyser] in
            guard let geyser else { return }
            disablePhysicsSafely(on: geyser)
            geyser.texture = frames[0]
        }

        geyser.run(SKAction.sequence([
            warnPulse,
            erupt,
            roarCycle,
            subside,
            SKAction.fadeOut(withDuration: 0.22),
            SKAction.removeFromParent(),
        ]))
    }

    // MARK: - World 6: 16-Bit Animated Orbital Plasma Laser (`laser_beam_1..3.png`)

    private func spawnLaserSweep(in scene: GameScene, near player: Player) {
        let beamY = player.position.y + CGFloat.random(in: -scene.size.height * 0.06...scene.size.height * 0.14)
        let beamW = scene.size.width * 1.15
        let centerX = player.position.x + scene.size.width * 0.12

        // 0.8s thin pulsing red targeting sightline
        let sight = SKSpriteNode(color: UIColor.red.withAlphaComponent(0.75), size: CGSize(width: beamW, height: 2.0))
        sight.position = CGPoint(x: centerX, y: beamY)
        sight.zPosition = 11
        scene.level.addChild(sight)
        registerActiveHazard(kind: .laserSweeps, x: centerX, y: beamY, duration: 1.35)

        let blink = SKAction.repeat(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.15, duration: 0.13),
            SKAction.fadeAlpha(to: 0.95, duration: 0.13),
        ]), count: 3)

        let fire = SKAction.run { [weak scene] in
            guard let scene else { return }
            sight.removeFromParent()

            let frames = (1...3).map { Self.pixelTexture("laser_beam_\($0)") }
            let beamH = max(32, scene.size.height * 0.12)
            let beam = SKSpriteNode(texture: frames[0], size: CGSize(width: beamW, height: beamH))
            beam.name = "worldHazard"
            beam.position = CGPoint(x: centerX, y: beamY)
            beam.zPosition = 11

            let body = SKPhysicsBody(rectangleOf: CGSize(width: beamW, height: beamH * 0.36))
            body.categoryBitMask = PhysicsCategory.hazard
            body.collisionBitMask = 0
            body.contactTestBitMask = PhysicsCategory.player
            body.isDynamic = false
            beam.physicsBody = body
            scene.level.addChild(beam)
            SoundEngine.shared.play(.rifleShoot)

            let anim = SKAction.repeat(SKAction.animate(with: frames, timePerFrame: 0.06), count: 3)
            beam.run(SKAction.sequence([
                anim,
                SKAction.fadeOut(withDuration: 0.10),
                SKAction.removeFromParent(),
            ]))
        }

        sight.run(SKAction.sequence([blink, fire]))
    }

    // MARK: - World 7: 16-Bit Animated Flaming Lunar Meteor (`lunar_meteor_1..3.png`)

    private func spawnMeteor(in scene: GameScene, near player: Player) {
        let startX = player.position.x + scene.size.width * CGFloat.random(in: 0.25...0.52)
        let startY = player.position.y + scene.size.height * 0.62

        let frames = (1...3).map { Self.pixelTexture("lunar_meteor_\($0)") }
        let texSize = frames[0].size()
        let spriteH = max(44, scene.size.height * 0.19)
        let spriteW = spriteH * (texSize.width / max(1, texSize.height))

        let meteor = SKSpriteNode(texture: frames[0], size: CGSize(width: spriteW, height: spriteH))
        meteor.name = "worldHazard"
        meteor.position = CGPoint(x: startX, y: startY)
        meteor.zPosition = 10

        // Hitbox centered on the asteroid rock head (bottom-left quadrant of the diagonal sprite)
        let rockRadius = spriteH * 0.22
        let body = SKPhysicsBody(circleOfRadius: rockRadius, center: CGPoint(x: -spriteW * 0.22, y: -spriteH * 0.22))
        body.categoryBitMask = PhysicsCategory.hazard
        body.collisionBitMask = 0
        body.contactTestBitMask = PhysicsCategory.player
        body.isDynamic = false
        meteor.physicsBody = body
        scene.level.addChild(meteor)
        registerActiveHazard(kind: .meteorShower, x: startX, y: startY, duration: 1.35, node: meteor)

        let flameAnim = SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: 0.08))
        meteor.run(flameAnim)

        let fall = SKAction.moveBy(x: -scene.size.width * 0.42, y: -scene.size.height * 1.25, duration: 1.35)
        meteor.run(SKAction.sequence([fall, SKAction.removeFromParent()]))
    }
}
