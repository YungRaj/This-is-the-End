//
//  Badge.swift
//  This is the End
//

import Foundation
import SpriteKit

enum BadgeType: Int, CaseIterable {
    case attack
    case aUpDDown
    case dUpADown
    case closeCall
    case dodgeAttack
    case lastStand
    case health
    case restoreHealth
    case coin
    case plusPUpTime
    case downEnemyA
    case run
    case jump
    case jumpAttack
    case god

    var assetName: String {
        switch self {
        case .attack: return "Attack"
        case .aUpDDown: return "AUpDDown"
        case .dUpADown: return "DUpADown"
        case .closeCall: return "CloseCall"
        case .dodgeAttack: return "DodgeAttack"
        case .lastStand: return "LastStand"
        case .health: return "Health"
        case .restoreHealth: return "RestoreHealth"
        case .coin: return "Coin"
        case .plusPUpTime: return "PlusPUpTime"
        case .downEnemyA: return "DownEnemyA"
        case .run: return "Run"
        case .jump: return "Jump"
        case .jumpAttack: return "JumpAttack"
        case .god: return "God"
        }
    }
}

class Badge: SKSpriteNode, CollectableItem {
    static let actionDisappearKey = "badgeDisappear"
    private static let badgeTypeKey = "badgeType"

    var type: BadgeType

    override class var supportsSecureCoding: Bool { true }

    init(type: BadgeType) {
        self.type = type
        let texture = SKTexture(imageNamed: type.assetName)
        super.init(texture: texture, color: .clear, size: texture.size())
    }

    required init?(coder aDecoder: NSCoder) {
        let raw = aDecoder.decodeInteger(forKey: Badge.badgeTypeKey)
        self.type = BadgeType(rawValue: raw) ?? .attack
        super.init(coder: aDecoder)
    }

    override func encode(with aCoder: NSCoder) {
        super.encode(with: aCoder)
        aCoder.encode(type.rawValue, forKey: Badge.badgeTypeKey)
    }

    func activate() {
        if let scene = self.scene as? GameScene {
            scene.state?.addBadge(self)
        }

        removeAllActions()
        physicsBody = nil

        let textures = [
            SKTexture(imageNamed: "sparkle1"),
            SKTexture(imageNamed: "sparkle2"),
            SKTexture(imageNamed: "sparkle3"),
        ]
        let disappear = SKAction.animate(with: textures, timePerFrame: 0.125)
        let remove = SKAction.run { [weak self] in
            self?.removeFromParent()
        }
        run(SKAction.sequence([disappear, remove]), withKey: Badge.actionDisappearKey)
    }
}
