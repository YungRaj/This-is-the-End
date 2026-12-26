//
//  GameAPI.swift
//  This is the End
//

import CoreGraphics
import Foundation
import SpriteKit

let kFrameRate: CGFloat = 60.0

struct PhysicsCategory {
    static let player: UInt32 = 0x1 << 0
    static let platform: UInt32 = 0x1 << 1
    static let level: UInt32 = 0x1 << 2
    static let enemy: UInt32 = 0x1 << 3
    static let block: UInt32 = 0x1 << 4
    static let item: UInt32 = 0x1 << 5
    static let bullet: UInt32 = 0x1 << 6
}

extension Notification.Name {
    static let gamePlayerState = Notification.Name("playerState")
    static let gameScore = Notification.Name("score")
    static let gameWorld = Notification.Name("world")
    static let gameLives = Notification.Name("lives")
    static let gameCoins = Notification.Name("coins")
    static let gameLevel = Notification.Name("level")
    static let gameHealth = Notification.Name("health")
    static let gameResume = Notification.Name("resumeGame")
    static let gameOver = Notification.Name("gameOver")
    static let gamePause = Notification.Name("pauseGame")
    static let gameSave = Notification.Name("saveGame")
    static let mainMenuPauseFrame = Notification.Name("mainMenuPauseFrame")
    static let mainMenuResumeFrame = Notification.Name("mainMenuResumeFrame")
}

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

func randomPowerUp() -> PowerUp {
    let type = PowerUpType.allCases.randomElement() ?? .health
    return PowerUp(type: type)
}

func randomBadge() -> Badge {
    let type = BadgeType.allCases.randomElement() ?? .attack
    return Badge(type: type)
}

func newCoin() -> Coin {
    return Coin()
}
