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

/// Movement/attack routine an enemy runs (one SNES-style "sprite behavior" per archetype).
enum EnemyBehavior {
    /// Ground patrol + chase + ranged telegraphed attack (taserBot, missileBot, alienA, bossV).
    case walker
    /// Contact-damage-only ground crawler (iceCrawler).
    case crawler
    /// Stationary gun emplacement firing bursts (sentryTurret).
    case turret
    /// Airborne sine-wave hover with a telegraphed dive-bomb (securityDrone, desertVulture).
    case flyer
    /// Hops toward the player in arcs (frostYeti).
    case hopper
    /// Hides underground (intangible), then erupts when the player is close (sandWorm).
    case burrower
    /// High-altitude sky-stalker that tracks overhead and swoops in a parabolic U-arc (angrySun, angryMoon).
    case celestial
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
    /// Movement/attack routine.
    var behavior: EnemyBehavior = .walker
    /// On-screen height as a fraction of the scene height; width follows the art's true aspect ratio.
    var heightScreenFraction: CGFloat = 1.0 / 5.0
    /// Spiked enemies hurt the player when stomped instead of dying.
    var isSpiked: Bool = false
    /// Projectiles fired per attack (sentry turret bursts).
    var burstCount: Int = 1
    /// Physics body width as a fraction of the sprite width (narrow for leggy, wide-canvas art).
    var bodyWidthFraction: CGFloat = 0.65
    /// Hop strength multiplier for hoppers (low-gravity moon leaps are bigger).
    var hopPower: CGFloat = 1.0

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
                projectileSpeed: 290,
                // Tall portrait art (320x520): ~1.6x Storm Six's height, never squashed.
                heightScreenFraction: 1.0 / 2.9
            )
        case .securityDrone:
            return EnemySpec(
                kind: .securityDrone, enemyType: .robot,
                maxHealth: 1, attackPower: 15, scoreValue: 150,
                moveSpeedTilesPerSec: 1.2, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 3.5, preferredRangeTiles: 0,
                telegraphDuration: 0.4, attackCooldown: 2.2,
                knockbackResistance: 0.2, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "securityDrone_1.png",
                walkTextures: ["securityDrone_1.png", "securityDrone_2.png"],
                walkFireTextures: ["securityDrone_dive.png"],
                fireTextures: ["securityDrone_dive.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .flyer, heightScreenFraction: 1.0 / 5.5
            )
        case .sentryTurret:
            return EnemySpec(
                kind: .sentryTurret, enemyType: .robot,
                maxHealth: 4, attackPower: 15, scoreValue: 250,
                moveSpeedTilesPerSec: 0, chaseSpeedMultiplier: 0,
                aggroRangeTiles: 6.5, preferredRangeTiles: 99,
                telegraphDuration: 0.5, attackCooldown: 2.6,
                knockbackResistance: 1.0, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "sentryTurret_idle.png",
                walkTextures: ["sentryTurret_idle.png"],
                walkFireTextures: ["sentryTurret_idle.png"],
                fireTextures: ["sentryTurret_idle.png", "sentryTurret_fire.png"],
                projectileTexture: "sentryTurret_bolt", projectileSpeed: 360,
                behavior: .turret, heightScreenFraction: 1.0 / 4.6, burstCount: 3
            )
        case .frostYeti:
            return EnemySpec(
                kind: .frostYeti, enemyType: .alien,
                maxHealth: 3, attackPower: 25, scoreValue: 200,
                moveSpeedTilesPerSec: 1.7, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 6.0, preferredRangeTiles: 0,
                telegraphDuration: 0.35, attackCooldown: 0.9,
                knockbackResistance: 0.5, canJumpGaps: true, artDefaultFacing: -1,
                standTexture: "frostYeti_crouch.png",
                walkTextures: ["frostYeti_crouch.png"],
                walkFireTextures: ["frostYeti_jump.png"],
                fireTextures: ["frostYeti_jump.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .hopper, heightScreenFraction: 1.0 / 4.0
            )
        case .iceCrawler:
            return EnemySpec(
                kind: .iceCrawler, enemyType: .alien,
                maxHealth: 3, attackPower: 20, scoreValue: 200,
                moveSpeedTilesPerSec: 0.8, chaseSpeedMultiplier: 1.6,
                aggroRangeTiles: 4.5, preferredRangeTiles: 0,
                telegraphDuration: 0, attackCooldown: 99,
                knockbackResistance: 0.9, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "iceCrawler_1.png",
                walkTextures: ["iceCrawler_1.png", "iceCrawler_2.png"],
                walkFireTextures: ["iceCrawler_1.png", "iceCrawler_2.png"],
                fireTextures: ["iceCrawler_1.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .crawler, heightScreenFraction: 1.0 / 6.0, isSpiked: true
            )
        case .desertVulture:
            return EnemySpec(
                kind: .desertVulture, enemyType: .alien,
                maxHealth: 2, attackPower: 20, scoreValue: 175,
                moveSpeedTilesPerSec: 1.6, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 4.5, preferredRangeTiles: 0,
                telegraphDuration: 0.3, attackCooldown: 1.8,
                knockbackResistance: 0.3, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "desertVulture_1.png",
                walkTextures: ["desertVulture_1.png", "desertVulture_2.png"],
                walkFireTextures: ["desertVulture_2.png"],
                fireTextures: ["desertVulture_2.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .flyer, heightScreenFraction: 1.0 / 5.0
            )
        case .sandWorm:
            return EnemySpec(
                kind: .sandWorm, enemyType: .alien,
                maxHealth: 3, attackPower: 25, scoreValue: 250,
                moveSpeedTilesPerSec: 0, chaseSpeedMultiplier: 0,
                aggroRangeTiles: 2.2, preferredRangeTiles: 0,
                telegraphDuration: 0.45, attackCooldown: 1.4,
                knockbackResistance: 1.0, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "sandWorm_mound.png",
                walkTextures: ["sandWorm_mound.png"],
                walkFireTextures: ["sandWorm_erupt.png"],
                fireTextures: ["sandWorm_erupt.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .burrower, heightScreenFraction: 1.0 / 3.8
            )
        case .camoSniper:
            return EnemySpec(
                kind: .camoSniper, enemyType: .cyborg,
                maxHealth: 2, attackPower: 25, scoreValue: 225,
                moveSpeedTilesPerSec: 0, chaseSpeedMultiplier: 0,
                aggroRangeTiles: 8.5, preferredRangeTiles: 99,
                telegraphDuration: 0.75, attackCooldown: 3.0,
                knockbackResistance: 1.0, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "camoSniper_idle.png",
                walkTextures: ["camoSniper_idle.png"],
                walkFireTextures: ["camoSniper_idle.png"],
                fireTextures: ["camoSniper_idle.png", "camoSniper_fire.png"],
                projectileTexture: "sentryTurret_bolt", projectileSpeed: 540,
                behavior: .turret, heightScreenFraction: 1.0 / 5.4
            )
        case .giantHornet:
            return EnemySpec(
                kind: .giantHornet, enemyType: .alien,
                maxHealth: 2, attackPower: 20, scoreValue: 175,
                moveSpeedTilesPerSec: 1.7, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 4.0, preferredRangeTiles: 0,
                telegraphDuration: 0.3, attackCooldown: 1.6,
                knockbackResistance: 0.3, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "giantHornet_1.png",
                walkTextures: ["giantHornet_1.png", "giantHornet_2.png"],
                walkFireTextures: ["giantHornet_dive.png"],
                fireTextures: ["giantHornet_dive.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .flyer, heightScreenFraction: 1.0 / 5.0
            )
        case .magmaCrawler:
            return EnemySpec(
                kind: .magmaCrawler, enemyType: .alien,
                maxHealth: 4, attackPower: 25, scoreValue: 250,
                moveSpeedTilesPerSec: 0.9, chaseSpeedMultiplier: 1.8,
                aggroRangeTiles: 5.0, preferredRangeTiles: 0,
                telegraphDuration: 0, attackCooldown: 99,
                knockbackResistance: 0.9, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "magmaCrawler_1.png",
                walkTextures: ["magmaCrawler_1.png", "magmaCrawler_2.png"],
                walkFireTextures: ["magmaCrawler_1.png", "magmaCrawler_2.png"],
                fireTextures: ["magmaCrawler_1.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .crawler, heightScreenFraction: 1.0 / 6.0, isSpiked: true
            )
        case .miningMech:
            return EnemySpec(
                kind: .miningMech, enemyType: .robot,
                maxHealth: 5, attackPower: 30, scoreValue: 350,
                moveSpeedTilesPerSec: 0.7, chaseSpeedMultiplier: 0.9,
                aggroRangeTiles: 7.0, preferredRangeTiles: 4.5,
                telegraphDuration: 0.5, attackCooldown: 2.2,
                knockbackResistance: 0.95, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "miningMech_stand.png",
                walkTextures: ["miningMech_walk_1.png", "miningMech_walk_2.png"],
                walkFireTextures: ["miningMech_walk_1.png", "miningMech_fire.png"],
                fireTextures: ["miningMech_stand.png", "miningMech_fire.png"],
                projectileTexture: "missileBot_missile", projectileSpeed: 260,
                heightScreenFraction: 1.0 / 3.6
            )
        case .cyborgTrooper:
            return EnemySpec(
                kind: .cyborgTrooper, enemyType: .cyborg,
                maxHealth: 3, attackPower: 20, scoreValue: 250,
                moveSpeedTilesPerSec: 1.5, chaseSpeedMultiplier: 1.3,
                aggroRangeTiles: 6.5, preferredRangeTiles: 3.5,
                telegraphDuration: 0.3, attackCooldown: 1.4,
                knockbackResistance: 0.6, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "cyborgTrooper_stand.png",
                walkTextures: ["cyborgTrooper_walk_1.png", "cyborgTrooper_walk_2.png"],
                walkFireTextures: ["cyborgTrooper_walk_1.png", "cyborgTrooper_fire.png"],
                fireTextures: ["cyborgTrooper_stand.png", "cyborgTrooper_fire.png"],
                projectileTexture: "plasma_bolt", projectileSpeed: 420,
                heightScreenFraction: 1.0 / 4.2, burstCount: 2, bodyWidthFraction: 0.45
            )
        case .sentinelOrb:
            return EnemySpec(
                kind: .sentinelOrb, enemyType: .robot,
                maxHealth: 2, attackPower: 20, scoreValue: 200,
                moveSpeedTilesPerSec: 1.3, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 4.0, preferredRangeTiles: 0,
                telegraphDuration: 0.45, attackCooldown: 1.8,
                knockbackResistance: 0.4, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "sentinelOrb_1.png",
                walkTextures: ["sentinelOrb_1.png", "sentinelOrb_2.png"],
                walkFireTextures: ["sentinelOrb_attack.png"],
                fireTextures: ["sentinelOrb_attack.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .flyer, heightScreenFraction: 1.0 / 5.5
            )
        case .lunarHopper:
            return EnemySpec(
                kind: .lunarHopper, enemyType: .alien,
                maxHealth: 2, attackPower: 20, scoreValue: 200,
                moveSpeedTilesPerSec: 2.2, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 6.5, preferredRangeTiles: 0,
                telegraphDuration: 0.3, attackCooldown: 0.8,
                knockbackResistance: 0.4, canJumpGaps: true, artDefaultFacing: -1,
                standTexture: "lunarHopper_crouch.png",
                walkTextures: ["lunarHopper_crouch.png"],
                walkFireTextures: ["lunarHopper_jump.png"],
                fireTextures: ["lunarHopper_jump.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .hopper, heightScreenFraction: 1.0 / 4.8,
                bodyWidthFraction: 0.35, hopPower: 1.2
            )
        case .craterWorm:
            return EnemySpec(
                kind: .craterWorm, enemyType: .alien,
                maxHealth: 4, attackPower: 30, scoreValue: 300,
                moveSpeedTilesPerSec: 0, chaseSpeedMultiplier: 0,
                aggroRangeTiles: 2.4, preferredRangeTiles: 0,
                telegraphDuration: 0.4, attackCooldown: 1.2,
                knockbackResistance: 1.0, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "craterWorm_mound.png",
                walkTextures: ["craterWorm_mound.png"],
                walkFireTextures: ["craterWorm_erupt.png"],
                fireTextures: ["craterWorm_erupt.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .burrower, heightScreenFraction: 1.0 / 3.6
            )
        case .angrySun:
            return EnemySpec(
                kind: .angrySun, enemyType: .alien,
                maxHealth: 3, attackPower: 25, scoreValue: 300,
                moveSpeedTilesPerSec: 2.2, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 7.5, preferredRangeTiles: 0,
                telegraphDuration: 0.55, attackCooldown: 2.6,
                knockbackResistance: 0.7, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "angrySun_1.png",
                walkTextures: ["angrySun_1.png", "angrySun_2.png"],
                walkFireTextures: ["angrySun_swoop.png"],
                fireTextures: ["angrySun_swoop.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .celestial, heightScreenFraction: 1.0 / 4.4,
                isSpiked: true, bodyWidthFraction: 0.55
            )
        case .angryMoon:
            return EnemySpec(
                kind: .angryMoon, enemyType: .alien,
                maxHealth: 3, attackPower: 25, scoreValue: 350,
                moveSpeedTilesPerSec: 2.4, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 7.5, preferredRangeTiles: 0,
                telegraphDuration: 0.5, attackCooldown: 2.4,
                knockbackResistance: 0.7, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "angryMoon_1.png",
                walkTextures: ["angryMoon_1.png", "angryMoon_2.png"],
                walkFireTextures: ["angryMoon_swoop.png"],
                fireTextures: ["angryMoon_swoop.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .celestial, heightScreenFraction: 1.0 / 4.4,
                isSpiked: true, bodyWidthFraction: 0.55
            )
        case .riotEnforcer:
            return EnemySpec(
                kind: .riotEnforcer, enemyType: .cyborg,
                maxHealth: 4, attackPower: 22, scoreValue: 220,
                moveSpeedTilesPerSec: 1.4, chaseSpeedMultiplier: 1.25,
                aggroRangeTiles: 6.0, preferredRangeTiles: 3.0,
                telegraphDuration: 0.30, attackCooldown: 1.7,
                knockbackResistance: 0.85, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "riotEnforcer_walk_1.png",
                walkTextures: ["riotEnforcer_walk_1.png", "riotEnforcer_walk_2.png"],
                walkFireTextures: ["riotEnforcer_fire.png"],
                fireTextures: ["riotEnforcer_fire.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 360,
                behavior: .walker, heightScreenFraction: 1.0 / 3.5,
                bodyWidthFraction: 0.62
            )
        case .cryoSniper:
            return EnemySpec(
                kind: .cryoSniper, enemyType: .cyborg,
                maxHealth: 3, attackPower: 24, scoreValue: 200,
                moveSpeedTilesPerSec: 0, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 7.5, preferredRangeTiles: 7.5,
                telegraphDuration: 0.42, attackCooldown: 2.2,
                knockbackResistance: 0.9, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "cryoSniper_idle.png",
                walkTextures: ["cryoSniper_idle.png"],
                walkFireTextures: ["cryoSniper_fire.png"],
                fireTextures: ["cryoSniper_fire.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 430,
                behavior: .turret, heightScreenFraction: 1.0 / 4.8,
                burstCount: 2, bodyWidthFraction: 0.52
            )
        case .duneScorpion:
            return EnemySpec(
                kind: .duneScorpion, enemyType: .alien,
                maxHealth: 3, attackPower: 24, scoreValue: 220,
                moveSpeedTilesPerSec: 1.45, chaseSpeedMultiplier: 1.25,
                aggroRangeTiles: 5.5, preferredRangeTiles: 3.0,
                telegraphDuration: 0.32, attackCooldown: 1.8,
                knockbackResistance: 0.45, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "duneScorpion_walk_1.png",
                walkTextures: ["duneScorpion_walk_1.png", "duneScorpion_walk_2.png"],
                walkFireTextures: ["duneScorpion_fire.png"],
                fireTextures: ["duneScorpion_fire.png"],
                projectileTexture: "alienA_projectile", projectileSpeed: 350,
                behavior: .walker, heightScreenFraction: 1.0 / 5.2,
                isSpiked: true, bodyWidthFraction: 0.68
            )
        case .sporeStalker:
            return EnemySpec(
                kind: .sporeStalker, enemyType: .alien,
                maxHealth: 3, attackPower: 22, scoreValue: 210,
                moveSpeedTilesPerSec: 0, chaseSpeedMultiplier: 1.0,
                aggroRangeTiles: 6.5, preferredRangeTiles: 6.5,
                telegraphDuration: 0.38, attackCooldown: 2.1,
                knockbackResistance: 1.0, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "sporeStalker_idle.png",
                walkTextures: ["sporeStalker_idle.png"],
                walkFireTextures: ["sporeStalker_fire.png"],
                fireTextures: ["sporeStalker_fire.png"],
                projectileTexture: "alienA_projectile", projectileSpeed: 320,
                behavior: .turret, heightScreenFraction: 1.0 / 4.4,
                isSpiked: true, burstCount: 2, bodyWidthFraction: 0.58
            )
        case .lavaBat:
            return EnemySpec(
                kind: .lavaBat, enemyType: .alien,
                maxHealth: 2, attackPower: 24, scoreValue: 220,
                moveSpeedTilesPerSec: 2.2, chaseSpeedMultiplier: 1.35,
                aggroRangeTiles: 6.5, preferredRangeTiles: 2.0,
                telegraphDuration: 0.35, attackCooldown: 2.0,
                knockbackResistance: 0.25, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "lavaBat_1.png",
                walkTextures: ["lavaBat_1.png", "lavaBat_2.png"],
                walkFireTextures: ["lavaBat_dive.png"],
                fireTextures: ["lavaBat_dive.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .flyer, heightScreenFraction: 1.0 / 5.2,
                bodyWidthFraction: 0.62
            )
        case .bioBrute:
            return EnemySpec(
                kind: .bioBrute, enemyType: .cyborg,
                maxHealth: 4, attackPower: 28, scoreValue: 300,
                moveSpeedTilesPerSec: 1.5, chaseSpeedMultiplier: 1.3,
                aggroRangeTiles: 6.0, preferredRangeTiles: 1.2,
                telegraphDuration: 0.35, attackCooldown: 1.5,
                knockbackResistance: 0.75, canJumpGaps: true, artDefaultFacing: -1,
                standTexture: "bioBrute_crouch.png",
                walkTextures: ["bioBrute_crouch.png"],
                walkFireTextures: ["bioBrute_jump.png"],
                fireTextures: ["bioBrute_jump.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 0,
                behavior: .hopper, heightScreenFraction: 1.0 / 3.9,
                bodyWidthFraction: 0.68, hopPower: 1.15
            )
        case .astroMecha:
            return EnemySpec(
                kind: .astroMecha, enemyType: .robot,
                maxHealth: 4, attackPower: 28, scoreValue: 340,
                moveSpeedTilesPerSec: 1.1, chaseSpeedMultiplier: 1.15,
                aggroRangeTiles: 7.0, preferredRangeTiles: 3.8,
                telegraphDuration: 0.35, attackCooldown: 1.9,
                knockbackResistance: 0.85, canJumpGaps: false, artDefaultFacing: -1,
                standTexture: "astroMecha_walk_1.png",
                walkTextures: ["astroMecha_walk_1.png", "astroMecha_walk_2.png"],
                walkFireTextures: ["astroMecha_fire.png"],
                fireTextures: ["astroMecha_fire.png"],
                projectileTexture: "taserBot_projectile", projectileSpeed: 400,
                behavior: .walker, heightScreenFraction: 1.0 / 3.9,
                burstCount: 2, bodyWidthFraction: 0.65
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
    /// Spawn point a flyer hovers around and returns to after a dive.
    private var homePosition: CGPoint?
    /// Phase clock for the flyer's sine-wave hover.
    private var hoverClock: TimeInterval = 0
    /// Start/target/progress state for a `.celestial` U-swoop arc.
    private var swoopStart: CGPoint = .zero
    private var swoopTarget: CGPoint = .zero
    private var swoopClock: TimeInterval = 0
    /// Maximum hit points (scaled up for later-world bosses).
    private(set) var maxHP: Int32 = 1
    /// World this Villain V fight belongs to; selects the boss move set and HP scaling.
    private(set) var bossWorld: Int = 1
    /// Index into the boss move rotation.
    private var bossMoveIndex = 0
    /// Remaining seconds of a boss dash charge.
    private var dashTimer: TimeInterval = 0
    /// Seconds since a boss leap started (`nil` when not leaping).
    private var leapClock: TimeInterval?
    /// World 7 final form, entered at 25% HP.
    private var isFinalForm = false
    /// Last known player x (used to aim leaps).
    private var lastPlayerX: CGFloat = 0
    /// Tile size cached from the latest AI update.
    private var cachedTileSize = CGSize(width: 40, height: 25)
    /// Compact health bar shown above damaged multi-HP enemies.
    private var healthBarBackground: SKSpriteNode?
    private var healthBarFill: SKSpriteNode?

    /// `true` for minions summoned mid-fight by Villain V.
    var isMinion: Bool = false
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
        let scaledHP = PlayerSettings.shared.difficulty.scaledEnemyHP(spec.maxHealth)
        self.health = scaledHP
        self.maxHP = scaledHP
        self.attackPower = spec.attackPower
        self.canJump = spec.canJumpGaps

        let texture = SKTexture(imageNamed: spec.standTexture)
        texture.filteringMode = .nearest
        super.init(texture: texture, color: .clear, size: size)
        self.name = kind.rawValue

        let body = makeChamferedPhysicsBody(size: CGSize(width: size.width * spec.bodyWidthFraction, height: size.height * 0.85))
        body.allowsRotation = false
        body.friction = 0.0
        body.restitution = 0.0
        body.mass = 3.0
        body.categoryBitMask = PhysicsCategory.enemy
        body.collisionBitMask = PhysicsCategory.platform | PhysicsCategory.block | PhysicsCategory.player
        body.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.bullet
        self.physicsBody = body
        switch spec.behavior {
        case .flyer, .celestial:
            // Flyers and celestial stalkers move freely through terrain; they still touch (and hurt) the player.
            body.affectedByGravity = false
            body.collisionBitMask = 0
            canAttack = false
        case .crawler:
            canAttack = false
        case .turret:
            canMove = false
            body.mass = 50
        case .burrower:
            canMove = false
            canAttack = false
            body.mass = 50
            setTangible(false)
        case .hopper:
            // Leapers hurt on contact but never physically fling the player (no body-slam launches).
            body.collisionBitMask = PhysicsCategory.platform | PhysicsCategory.block
        case .walker:
            break
        }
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
        lastPlayerX = player.position.x
        cachedTileSize = tileSize

        if spec.kind == .bossV && updateBossMovement(dt: dt, grid: grid, tileSize: tileSize, gridOrigin: gridOrigin) {
            return
        }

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

        switch spec.behavior {
        case .flyer:
            updateFlyer(dt: dt, player: player, tileSize: tileSize)
            return
        case .hopper:
            updateHopper(dt: dt, player: player, grid: grid, tileSize: tileSize, gridOrigin: gridOrigin)
            return
        case .burrower:
            updateBurrower(dt: dt, player: player, tileSize: tileSize)
            return
        case .celestial:
            updateCelestial(dt: dt, player: player, tileSize: tileSize)
            return
        case .walker, .crawler, .turret:
            break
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
                if spec.kind == .bossV {
                    performBossMove()
                } else {
                    fireProjectile()
                }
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

    // MARK: - Villain V boss patterns

    /// Boss attacks. Villain V learns a new trick in every world.
    enum BossMove {
        /// Missile salvo (doubles when enraged).
        case salvo
        /// Fan of 3 (5 when enraged) angled shots.
        case spread
        /// Leaps at the player and sends shockwaves both ways on landing.
        case leap
        /// Fast horizontal charge (stops at ledges).
        case dash
        /// Calls in two world-themed minions.
        case summon
    }

    /// Villain V's move rotation for `world` (World 7 uses everything).
    static func bossMoves(for world: Int) -> [BossMove] {
        switch world {
        case 1: return [.salvo]
        case 2: return [.salvo, .leap]
        case 3: return [.salvo, .spread]
        case 4: return [.spread, .summon, .salvo]
        case 5: return [.leap, .spread, .salvo]
        case 6: return [.dash, .spread, .summon]
        default: return [.salvo, .leap, .spread, .dash, .summon]
        }
    }

    /// Minion kind Villain V summons in `world`.
    static func bossMinion(for world: Int) -> EnemyKind {
        switch world {
        case 4: return .giantHornet
        case 5: return .magmaCrawler
        case 6: return .sentinelOrb
        case 7: return .lunarHopper
        default: return .securityDrone
        }
    }

    /// Prepares a Villain V fight for `world`: HP grows 30% per world.
    func configureBoss(world: Int) {
        bossWorld = max(1, world)
        let scale = 1.0 + 0.3 * Double(bossWorld - 1)
        maxHP = Int32((Double(spec.maxHealth) * scale).rounded())
        health = maxHP
    }

    /// Cooldown between boss moves (shorter when enraged / in final form).
    private var bossCooldown: TimeInterval {
        spec.attackCooldown * (isFinalForm ? 0.45 : (isEnraged ? 0.7 : 1.0))
    }

    /// Runs the next move in the boss rotation.
    private func performBossMove() {
        let moves = Self.bossMoves(for: bossWorld)
        let move = moves[bossMoveIndex % moves.count]
        bossMoveIndex += 1
        switch move {
        case .salvo:
            fireProjectile()
        case .spread:
            fireSpread()
        case .leap:
            let tile = cachedTileSize
            let dxToPlayer = lastPlayerX - position.x
            let vx = max(-tile.width * 4.5, min(tile.width * 4.5, dxToPlayer / 0.9))
            physicsBody?.velocity = CGVector(dx: vx, dy: tile.height * 16)
            leapClock = 0
            finishBossMove()
        case .dash:
            dashTimer = 0.6
            run(SKAction.sequence([
                SKAction.colorize(with: .orange, colorBlendFactor: 0.5, duration: 0.1),
                SKAction.wait(forDuration: 0.5),
                SKAction.colorize(withColorBlendFactor: 0, duration: 0.1),
            ]))
            finishBossMove()
        case .summon:
            if let gameScene = scene as? GameScene {
                let kind = Self.bossMinion(for: bossWorld)
                for side in [-1.0, 1.0] as [CGFloat] {
                    gameScene.spawnMinion(kind: kind, nearX: position.x + side * cachedTileSize.width * 2.5)
                }
                gameScene.showFloatingText("MINIONS!", at: position, color: .orange)
            }
            fireProjectile()
        }
    }

    private func finishBossMove() {
        attackTimer = bossCooldown
        state = .recover
        stateTimer = 0.5
    }

    /// Fires a fan of angled shots toward the player.
    private func fireSpread() {
        removeAction(forKey: Self.walkActionKey)
        let angles: [CGFloat] = (isEnraged || isFinalForm) ? [-0.5, -0.25, 0, 0.25, 0.5] : [-0.3, 0, 0.3]
        if let name = spec.fireTextures.first { texture = texture(named: name) }
        for a in angles {
            spawnEnemyBullet(angle: a)
        }
        finishBossMove()
    }

    /// Handles in-progress leaps (shockwave on landing) and dashes. Returns `true` if it consumed the frame.
    private func updateBossMovement(dt: TimeInterval, grid: TileGrid, tileSize: CGSize, gridOrigin: CGPoint) -> Bool {
        if let clock = leapClock {
            let t = clock + dt
            leapClock = t
            let landed = t > 0.3 && abs(physicsBody?.velocity.dy ?? 0) < 5
            if landed || t > 3.0 {
                leapClock = nil
                physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
                if landed { emitShockwaves() }
            }
            return true
        }
        if dashTimer > 0 {
            dashTimer -= dt
            let col = Int(floor((position.x - gridOrigin.x) / tileSize.width))
            let row = max(1, Int(floor((position.y - size.height * 0.425 + tileSize.height * 0.25 - gridOrigin.y) / tileSize.height)))
            let dir = facing > 0 ? 1 : -1
            let blocked = !grid.isSolid(col: col + dir, row: row - 1) || grid.isSolid(col: col + dir, row: row)
            if blocked || dashTimer <= 0 {
                dashTimer = 0
                physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
            } else {
                physicsBody?.velocity = CGVector(dx: facing * tileSize.width * 6, dy: physicsBody?.velocity.dy ?? 0)
            }
            return true
        }
        return false
    }

    /// Ground shockwaves sent left and right when a boss leap lands.
    private func emitShockwaves() {
        guard let gameScene = scene as? GameScene else { return }
        gameScene.shakeCamera(intensity: 8)
        SoundEngine.shared.play(.explosion)
        let savedFacing = facing
        for dir in [-1.0, 1.0] as [CGFloat] {
            facing = dir
            spawnEnemyBullet(angle: 0, yOffset: -size.height * 0.38)
        }
        facing = savedFacing
    }

    // MARK: - Special behaviors (one routine per SNES-style sprite behavior)

    private func texture(named name: String) -> SKTexture {
        let tex = SKTexture(imageNamed: name)
        tex.filteringMode = .nearest
        return tex
    }

    /// Turns contact/collision with the player and bullets on or off (burrowed sandworms are intangible).
    private func setTangible(_ on: Bool) {
        guard let body = physicsBody else { return }
        body.categoryBitMask = on ? PhysicsCategory.enemy : 0
        body.contactTestBitMask = on ? (PhysicsCategory.player | PhysicsCategory.bullet) : 0
        body.collisionBitMask = on
            ? (PhysicsCategory.platform | PhysicsCategory.block | PhysicsCategory.player)
            : (PhysicsCategory.platform | PhysicsCategory.block)
    }

    /// Celestial sky-stalker (Angry Sun / Angry Moon): hovers high in the sky tracking slightly
    /// ahead of Storm Six, spins/flashes as a telegraph, then sweeps down in a parabolic U-arc
    /// through the player's position and climbs back into the sky.
    private func updateCelestial(dt: TimeInterval, player: Player, tileSize: CGSize) {
        guard let body = physicsBody else { return }
        if homePosition == nil {
            position.y += tileSize.height * 6.0
            homePosition = position
        }
        let home = homePosition ?? position
        hoverClock += dt
        let dx = player.position.x - position.x
        let swoopDuration: TimeInterval = 1.35

        switch state {
        case .telegraph:
            body.velocity = .zero
            stateTimer -= dt
            // Rapid wobble/spin wind-up before swooping!
            zRotation = CGFloat(sin(hoverClock * 28.0)) * 0.25
            if stateTimer <= 0 {
                zRotation = 0
                state = .attack
                swoopStart = position
                swoopTarget = CGPoint(x: player.position.x, y: player.position.y + tileSize.height * 0.4)
                swoopClock = 0
                facing = dx >= 0 ? 1 : -1
            }
        case .attack:
            body.velocity = .zero
            swoopClock += dt
            let u = min(1.0, CGFloat(swoopClock / swoopDuration))
            // Smooth parabolic U-arc: passes through swoopTarget at u = 0.5 and climbs back to sky altitude at u = 1.
            let spanX = (swoopTarget.x - swoopStart.x) * 2.0
            let clampedSpanX = max(-tileSize.width * 7.0, min(tileSize.width * 7.0, spanX))
            let newX = swoopStart.x + clampedSpanX * u
            let dropY = swoopStart.y - swoopTarget.y
            let arcY = swoopStart.y - dropY * (4.0 * u * (1.0 - u))
            position = CGPoint(x: newX, y: arcY)
            if u >= 1.0 {
                state = .patrol
                attackTimer = spec.attackCooldown
                removeAction(forKey: Self.fireActionKey)
                ensureWalkAnimation()
            }
        default:
            state = .patrol
            zRotation = 0
            // Hover high in the sky, stalking within a bounded patrol zone around its home point.
            let maxRoam = tileSize.width * 9.0
            let desiredX = max(home.x - maxRoam, min(home.x + maxRoam, player.position.x + tileSize.width * 2.2))
            let desiredY = max(home.y - tileSize.height * 1.5, player.position.y + tileSize.height * 5.2)
                + CGFloat(sin(hoverClock * 3.2)) * tileSize.height * 0.7
            let vx = max(-spec.moveSpeedTilesPerSec * tileSize.width,
                         min(spec.moveSpeedTilesPerSec * tileSize.width, (desiredX - position.x) * 2.0))
            let vy = (desiredY - position.y) * 2.2
            body.velocity = CGVector(dx: vx, dy: vy)
            facing = dx >= 0 ? 1 : -1
            ensureWalkAnimation()

            if attackTimer <= 0 && abs(dx) < spec.aggroRangeTiles * tileSize.width {
                state = .telegraph
                stateTimer = spec.telegraphDuration
                removeAction(forKey: Self.walkActionKey)
                if let name = spec.fireTextures.first { texture = texture(named: name) }
                let flashColor: SKColor = (spec.kind == .angrySun) ? .yellow : .cyan
                run(SKAction.sequence([
                    SKAction.colorize(with: flashColor, colorBlendFactor: 0.6, duration: spec.telegraphDuration * 0.5),
                    SKAction.colorize(withColorBlendFactor: 0, duration: spec.telegraphDuration * 0.5),
                ]))
            }
        }
        applyFacingScale()
    }

    /// Flyer: hovers on a sine wave around its home point, then telegraphs and dive-bombs the player
    /// when he passes underneath, and climbs back home afterwards.
    private func updateFlyer(dt: TimeInterval, player: Player, tileSize: CGSize) {
        guard let body = physicsBody else { return }
        if homePosition == nil {
            // Spawned on the floor marker; take off to cruising altitude.
            position.y += tileSize.height * 3.5
            homePosition = position
        }
        let home = homePosition ?? position
        hoverClock += dt
        let dx = player.position.x - position.x

        switch state {
        case .telegraph:
            body.velocity = .zero
            stateTimer -= dt
            if stateTimer <= 0 {
                state = .attack
                stateTimer = 1.1
                let vx = player.position.x - position.x
                let vy = player.position.y - position.y
                let len = max(1, hypot(vx, vy))
                let speed = tileSize.width * 3.6
                body.velocity = CGVector(dx: vx / len * speed, dy: vy / len * speed)
            }
        case .attack:
            stateTimer -= dt
            if stateTimer <= 0 || position.y < player.position.y - tileSize.height * 1.5 {
                state = .recover
            }
        case .recover:
            let hx = home.x - position.x
            let hy = home.y - position.y
            let len = hypot(hx, hy)
            if len < tileSize.height * 0.8 {
                state = .patrol
                attackTimer = spec.attackCooldown
                removeAction(forKey: Self.fireActionKey)
                ensureWalkAnimation()
            } else {
                let speed = tileSize.width * 1.8
                body.velocity = CGVector(dx: hx / len * speed, dy: hy / len * speed)
            }
        default:
            state = .patrol
            let range = tileSize.width * 2.5
            if position.x < home.x - range { facing = 1 } else if position.x > home.x + range { facing = -1 }
            let bob = CGFloat(cos(hoverClock * 3.0)) * tileSize.height * 1.2
            body.velocity = CGVector(
                dx: facing * spec.moveSpeedTilesPerSec * tileSize.width,
                dy: bob + (home.y - position.y) * 0.8
            )
            ensureWalkAnimation()
            let below = position.y - player.position.y
            if attackTimer <= 0 && abs(dx) < spec.aggroRangeTiles * tileSize.width
                && below > tileSize.height * 0.5 && below < tileSize.height * 10 {
                state = .telegraph
                stateTimer = spec.telegraphDuration
                facing = dx >= 0 ? 1 : -1
                removeAction(forKey: Self.walkActionKey)
                if let name = spec.fireTextures.first { texture = texture(named: name) }
                run(SKAction.sequence([
                    SKAction.colorize(with: .red, colorBlendFactor: 0.5, duration: spec.telegraphDuration * 0.5),
                    SKAction.colorize(withColorBlendFactor: 0, duration: spec.telegraphDuration * 0.5),
                ]))
            }
        }
        applyFacingScale()
    }

    /// Hopper: crouches, then leaps toward the player in arcs (small hops in place when idle),
    /// never hopping into a pit.
    private func updateHopper(dt: TimeInterval, player: Player, grid: TileGrid, tileSize: CGSize, gridOrigin: CGPoint) {
        guard let body = physicsBody else { return }
        let grounded = abs(body.velocity.dy) < 5
        guard grounded else {
            if let name = spec.fireTextures.first { texture = texture(named: name) }
            return
        }
        texture = texture(named: spec.standTexture)
        body.velocity = CGVector(dx: 0, dy: body.velocity.dy)
        stateTimer -= dt
        guard stateTimer <= 0 else { return }

        let dx = player.position.x - position.x
        let chasing = abs(dx) < spec.aggroRangeTiles * tileSize.width
            && abs(player.position.y - position.y) < tileSize.height * 5
        if chasing { facing = dx >= 0 ? 1 : -1 }
        let col = Int(floor((position.x - gridOrigin.x) / tileSize.width))
        let bodyBottomY = position.y - size.height * 0.425
        let row = max(1, Int(floor((bodyBottomY + tileSize.height * 0.25 - gridOrigin.y) / tileSize.height)))
        let dir = facing > 0 ? 1 : -1
        if !grid.isSolid(col: col + dir * 2, row: row - 1) || grid.isSolid(col: col + dir, row: row) {
            facing = -facing
        }
        let power: CGFloat = chasing ? 1.0 : 0.55
        body.velocity = CGVector(
            dx: facing * tileSize.width * spec.moveSpeedTilesPerSec * power,
            dy: tileSize.height * 13 * power * spec.hopPower
        )
        stateTimer = chasing ? spec.attackCooldown : spec.attackCooldown * 1.6
        applyFacingScale()
    }

    /// Burrower: an intangible sand mound until the player is close, then a rumbling telegraph,
    /// an eruption (tangible, damaging, shootable), and back underground.
    private func updateBurrower(dt: TimeInterval, player: Player, tileSize: CGSize) {
        physicsBody?.velocity = CGVector(dx: 0, dy: physicsBody?.velocity.dy ?? 0)
        let dx = player.position.x - position.x
        switch state {
        case .telegraph:
            stateTimer -= dt
            if stateTimer <= 0 {
                state = .attack
                stateTimer = 1.3
                removeAction(forKey: "rumble")
                if let name = spec.fireTextures.first { texture = texture(named: name) }
                setTangible(true)
                SoundEngine.shared.play(.stomp)
            }
        case .attack, .stunned:
            stateTimer -= dt
            if stateTimer <= 0 {
                state = .recover
                texture = texture(named: spec.standTexture)
                setTangible(false)
                attackTimer = spec.attackCooldown
            }
        default:
            state = .patrol
            facing = dx >= 0 ? 1 : -1
            applyFacingScale()
            if attackTimer <= 0 && abs(dx) < spec.aggroRangeTiles * tileSize.width
                && abs(player.position.y - position.y) < tileSize.height * 4 {
                state = .telegraph
                stateTimer = spec.telegraphDuration
                let shake = SKAction.sequence([
                    SKAction.moveBy(x: 3, y: 0, duration: 0.04),
                    SKAction.moveBy(x: -3, y: 0, duration: 0.04),
                ])
                run(SKAction.repeatForever(shake), withKey: "rumble")
            }
        }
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
            if self.spec.burstCount > 1 {
                // Sentry turret: rapid follow-up shots in the same burst.
                var burst: [SKAction] = []
                for _ in 1..<self.spec.burstCount {
                    burst.append(SKAction.wait(forDuration: 0.16))
                    burst.append(SKAction.run { [weak self] in
                        guard let self, self.state != .dead else { return }
                        self.spawnEnemyBullet()
                    })
                }
                self.run(SKAction.sequence(burst))
            }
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
    private func spawnEnemyBullet(angle: CGFloat = 0, yOffset: CGFloat = 0) {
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

        let localSpawn = CGPoint(x: position.x + facing * (size.width * 0.48), y: position.y + yOffset)
        let projSpeed = spec.projectileSpeed * PlayerSettings.shared.difficulty.projectileSpeedMultiplier
        let sceneSpawn = parentNode.convert(localSpawn, to: gameScene)
        gameScene.registerEnemyBullet(bullet)
        bullet.shoot(at: sceneSpawn, direction: facing, speed: projSpeed)
        if angle != 0, bullet.physicsBody?.categoryBitMask == PhysicsCategory.enemyBullet {
            bullet.physicsBody?.velocity = CGVector(
                dx: facing * projSpeed * cos(angle),
                dy: projSpeed * sin(angle)
            )
            bullet.zRotation = -facing * angle
        }
    }

    /// Updates or creates the compact pixel HP bar above damaged multi-HP enemies.
    private func updateHealthBar() {
        guard maxHP > 1, health > 0 else {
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

        let ratio = max(0, min(1, CGFloat(health) / CGFloat(maxHP)))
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
        if spec.kind == .bossV && bossWorld >= GameLevel.finalWorld && !isFinalForm && isEnraged && health <= maxHP / 4 {
            // World 7 finale: Villain V's final form.
            isFinalForm = true
            if let gameScene = scene as? GameScene {
                gameScene.showFloatingText("FINAL FORM!", at: position, color: .magenta)
                gameScene.shakeCamera(intensity: 12)
            }
            run(SKAction.colorize(with: .magenta, colorBlendFactor: 0.35, duration: 0.2))
        }
        if spec.kind == .bossV && !isEnraged && health <= maxHP / 2 {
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
