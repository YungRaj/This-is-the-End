//
//  Protocols.swift
//  This is the End
//

import Foundation

/// Shared behavior contract for animated characters (``Player`` and ``Enemy``) in ``GameScene``.
protocol MovingObject: AnyObject {
    /// Performs per-frame AI or input-driven state updates.
    func action()
    /// Executes horizontal walking/running movement and animations.
    func move()
    /// Executes a stationary attack action.
    func attack()
    /// Executes simultaneous movement and attack (run-and-gun).
    func moveAndAttack()
    /// Executes a vertical jump impulse and animation.
    func jump()
    /// Plays the character's death sequence and handles cleanup or game over.
    func death()
}

extension MovingObject {
    func move() {}
    func attack() {}
    func moveAndAttack() {}
    func jump() {}
    func death() {}
}

/// Behavior contract for items that can be picked up by the player (``Coin``, ``PowerUp``, ``Badge``).
protocol CollectableItem: AnyObject {
    /// Applies the collectible's effect to ``GameData`` and plays its pickup animation.
    func activate()
}

/// Delegate notified when a ``Bullet`` is destroyed or leaves the scene bounds.
protocol BulletDelegate: AnyObject {
    /// Removes the specified bullet from the owner's active projectile list.
    /// - Parameter bullet: The ``Bullet`` instance to untrack.
    func removeBullet(_ bullet: Bullet)
}
