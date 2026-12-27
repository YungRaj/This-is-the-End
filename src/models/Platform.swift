//
//  Platform.swift
//  This is the End
//

import SpriteKit

/// Static terrain platform sprite node that supports the player and enemies in ``GameScene``.
class Platform: SKSpriteNode {
    /// Node name given to `M` moving platforms so the player's foot sensor can recognize them.
    static let movingPlatformName = "movingPlatform"
}
