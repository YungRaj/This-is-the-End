//
//  Platform.swift
//  This is the End
//

import SpriteKit

/// Static terrain platform sprite node that supports the player and enemies in ``GameScene``.
class Platform: SKSpriteNode {
    /// Node name given to `M` moving platforms so the player's foot sensor can recognize them.
    static let movingPlatformName = "movingPlatform"
    /// Node name given to `S` sloped ramps so the player's foot sensor can apply slope movement.
    static let slopePlatformName = "slopePlatform"
    /// `userData` key storing the ramp grade (`dy / dx`) on a sloped terrain node.
    static let slopeRatioKey = "slopeRatio"
}
