//
//  GameAPI.swift
//  This is the End
//

import CoreGraphics
import Foundation
import SpriteKit

/// Target simulation frame rate in frames per second.
let kFrameRate: CGFloat = 60.0

/// Disjoint SpriteKit physics category bitmasks used for collision and contact filtering.
struct PhysicsCategory {
    /// The player character (Storm Six).
    static let player: UInt32 = 0x1 << 0
    /// Static platform tiles.
    static let platform: UInt32 = 0x1 << 1
    /// Level boundary nodes.
    static let level: UInt32 = 0x1 << 2
    /// Enemy characters (`taserBot`, `missileBot`, `alienA`).
    static let enemy: UInt32 = 0x1 << 3
    /// Interactive blocks such as mystery blocks.
    static let block: UInt32 = 0x1 << 4
    /// Collectable items (`Coin`, `PowerUp`, `Badge`).
    static let item: UInt32 = 0x1 << 5
    /// Player-fired projectiles.
    static let bullet: UInt32 = 0x1 << 6
    /// Enemy-fired projectiles (`taserBot_projectile`, `missileBot_missile`, `alienA_projectile`).
    static let enemyBullet: UInt32 = 0x1 << 7
    /// Level exit goal portal.
    static let goal: UInt32 = 0x1 << 8
    /// Floor hazard spikes / energy traps.
    static let hazard: UInt32 = 0x1 << 9
    /// Mid-level checkpoint beacon.
    static let checkpoint: UInt32 = 0x1 << 10
    /// High-launch jump pad / boost spring.
    static let jumpPad: UInt32 = 0x1 << 11
    /// Crumbling / falling bridge platform (`F` directive).
    static let fallingBridge: UInt32 = 0x1 << 12
}

/// Application-wide `NotificationCenter` event names for HUD updates and lifecycle coordination.
extension Notification.Name {
    /// Posted when the player state changes.
    static let gamePlayerState = Notification.Name("playerState")
    /// Posted when ``GameData/score`` changes; `object` is an `NSNumber`.
    static let gameScore = Notification.Name("score")
    /// Posted when ``GameData/worlds`` changes; `object` is an `NSNumber`.
    static let gameWorld = Notification.Name("world")
    /// Posted when ``GameData/lives`` changes; `object` is an `NSNumber`.
    static let gameLives = Notification.Name("lives")
    /// Posted when ``GameData/coins`` changes; `object` is an `NSNumber`.
    static let gameCoins = Notification.Name("coins")
    /// Posted when ``GameData/levels`` changes; `object` is an `NSNumber`.
    static let gameLevel = Notification.Name("level")
    /// Posted when ``GameData/health`` changes; `object` is an `NSNumber`.
    static let gameHealth = Notification.Name("health")
    /// Posted by ``InterruptGameMenuVC`` to unpause gameplay.
    static let gameResume = Notification.Name("resumeGame")
    /// Posted by ``InterruptGameMenuVC`` when the user activates a stored Power-Up from the Pause Loadout bar.
    static let useStoredPowerUp = Notification.Name("useStoredPowerUp")
    /// Posted by ``GameScene`` when the player dies or falls out of bounds.
    static let gameOver = Notification.Name("gameOver")
    /// Posted by ``GameScene`` when gameplay is paused.
    static let gamePause = Notification.Name("pauseGame")
    /// Posted by ``GameScene`` when the player reaches the level exit portal.
    static let gameLevelCompleted = Notification.Name("levelCompleted")
    /// Posted by ``GameScene`` when the player completes the final level of a world.
    static let gameWorldCompleted = Notification.Name("worldCompleted")
    /// Posted by ``InterruptGameMenuVC`` to persist the active ``GameData`` slot.
    static let gameSave = Notification.Name("saveGame")
    /// Posted by ``AppDelegate`` when the app resigns active while on the main menu.
    static let mainMenuPauseFrame = Notification.Name("mainMenuPauseFrame")
    /// Posted by ``AppDelegate`` when the app returns to foreground while on the main menu.
    static let mainMenuResumeFrame = Notification.Name("mainMenuResumeFrame")
}

/// Safely disables a SpriteKit `SKPhysicsBody` immediately (clearing all masks so no further
/// contacts or collisions occur during the current Box2D step) and detaches it on the next run-loop turn
/// to prevent SpriteKit from leaving orphaned "ghost" collision fixtures behind.
func disablePhysicsSafely(on node: SKNode) {
    if let body = node.physicsBody {
        body.categoryBitMask = 0
        body.collisionBitMask = 0
        body.contactTestBitMask = 0
        body.isDynamic = false
        body.velocity = .zero
    }
    DispatchQueue.main.async { [weak node] in
        node?.physicsBody = nil
    }
}

/// Builds an 8-vertex convex chamfered-corner `SKPhysicsBody` centered at `(0, 0)`.
///
/// Beveling the bottom corners prevents Box2D "ghost vertex" snagging when dynamic characters
/// slide across adjacent static tiles, blocks, or moving-platform edges.
func makeChamferedPhysicsBody(size: CGSize, center: CGPoint = .zero) -> SKPhysicsBody {
    let hw = size.width * 0.5
    let hh = size.height * 0.5
    let cx = min(hw * 0.25, hh * 0.15)
    let cy = min(hh * 0.12, hw * 0.25)
    let ox = center.x, oy = center.y

    let path = CGMutablePath()
    path.move(to: CGPoint(x: ox - hw + cx, y: oy - hh))
    path.addLine(to: CGPoint(x: ox + hw - cx, y: oy - hh))
    path.addLine(to: CGPoint(x: ox + hw, y: oy - hh + cy))
    path.addLine(to: CGPoint(x: ox + hw, y: oy + hh - cy))
    path.addLine(to: CGPoint(x: ox + hw - cx, y: oy + hh))
    path.addLine(to: CGPoint(x: ox - hw + cx, y: oy + hh))
    path.addLine(to: CGPoint(x: ox - hw, y: oy + hh - cy))
    path.addLine(to: CGPoint(x: ox - hw, y: oy - hh + cy))
    path.closeSubpath()

    return SKPhysicsBody(polygonFrom: path)
}

/// Checks whether a node overlaps any platform or block rectangle in its owning ``GameScene``.
/// - Parameter node: The SpriteKit node to test against level geometry.
/// - Returns: `true` if `node` intersects any registered platform or block; otherwise `false`.
func checkAllCollisions(_ node: SKNode) -> Bool {
    guard let scene = node.scene as? GameScene else {
        return false
    }
    for rectangle in scene.rectangles {
        if checkCollision(node, rectangle) {
            return true
        }
    }
    return false
}

/// Performs an axis-aligned bounding box (AABB) overlap test between two SpriteKit nodes.
///
/// Node `a` uses a narrowed horizontal hitbox (`±15%` of its frame width) to match Storm Six's torso,
/// while node `b` uses its full bounding box.
/// - Parameters:
///   - a: The first node (typically the player).
///   - b: The second node (typically a platform or block).
/// - Returns: `true` if the two bounding boxes overlap; otherwise `false`.
func checkCollision(_ a: SKNode, _ b: SKNode) -> Bool {
    let aTopLeftX = a.position.x - a.frame.size.width * 0.15
    let aTopLeftY = a.position.y + a.frame.size.height / 2
    let aBottomRightX = a.position.x + a.frame.size.width * 0.15
    let aBottomRightY = a.position.y - a.frame.size.height / 2

    let bTopLeftX = b.position.x - b.frame.size.width / 2
    let bTopLeftY = b.position.y + b.frame.size.height / 2
    let bBottomRightX = b.position.x + b.frame.size.width / 2
    let bBottomRightY = b.position.y - b.frame.size.height / 2

    return !(bTopLeftX >= aBottomRightX || aTopLeftX >= bBottomRightX || aBottomRightY >= bTopLeftY ||
             bBottomRightY >= aTopLeftY)
}

/// Creates a randomized collectible item for mystery block drops.
/// - Returns: A newly instantiated ``Badge``, ``PowerUp``, or ``Coin``.
func randomItem() -> SKSpriteNode & CollectableItem {
    let total = (BadgeType.allCases.count + PowerUpType.allCases.count) * 2
    let value = Int.random(in: 0..<total)

    if value == 10 {
        return randomBadge()
    } else if value % 2 == 0 {
        return randomPowerUp()
    } else {
        return newCoin()
    }
}

/// Creates a ``PowerUp`` with a uniformly random ``PowerUpType``.
/// - Returns: A newly instantiated ``PowerUp``.
func randomPowerUp() -> PowerUp {
    let type = PowerUpType.allCases.randomElement() ?? .health
    return PowerUp(type: type)
}

/// Creates a ``Badge`` with a uniformly random ``BadgeType``.
/// - Returns: A newly instantiated ``Badge``.
func randomBadge() -> Badge {
    let type = BadgeType.allCases.randomElement() ?? .attack
    return Badge(type: type)
}

/// Creates a new animated ``Coin`` collectible.
/// - Returns: A newly instantiated ``Coin``.
func newCoin() -> Coin {
    return Coin()
}
