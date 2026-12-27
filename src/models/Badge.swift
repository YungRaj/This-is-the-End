//
//  Badge.swift
//  This is the End
//

import Foundation
import SpriteKit

/// All 15 collectible badge variants available in gameplay and the in-game Store.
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

    /// The PNG texture filename (without extension) representing this badge.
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

/// A collectible badge sprite node that can be persisted in ``GameData`` via `NSSecureCoding`.
class Badge: SKSpriteNode, CollectableItem {
    /// `SKAction` key used while playing the sparkle pickup animation.
    static let actionDisappearKey = "badgeDisappear"
    private static let badgeTypeKey = "badgeType"

    /// The specific ``BadgeType`` represented by this node.
    var type: BadgeType

    override class var supportsSecureCoding: Bool { true }

    /// Initializes a badge sprite with the texture corresponding to `type`.
    /// - Parameter type: The badge variant to create.
    init(type: BadgeType) {
        self.type = type
        let texture = SKTexture(imageNamed: type.assetName)
        super.init(texture: texture, color: .clear, size: texture.size())
    }

    /// Decodes a badge and its ``type`` using `NSSecureCoding`.
    required init?(coder aDecoder: NSCoder) {
        let raw = aDecoder.decodeInteger(forKey: Badge.badgeTypeKey)
        self.type = BadgeType(rawValue: raw) ?? .attack
        super.init(coder: aDecoder)
    }

    /// Encodes the badge and its ``type`` using `NSSecureCoding`.
    override func encode(with aCoder: NSCoder) {
        super.encode(with: aCoder)
        aCoder.encode(type.rawValue, forKey: Badge.badgeTypeKey)
    }

    /// Adds this badge to the active ``GameData``, disables physics, and plays the sparkle removal animation.
    func activate() {
        if let scene = self.scene as? GameScene {
            scene.state?.addBadge(self)
        }

        removeAllActions()
        disablePhysicsSafely(on: self)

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
