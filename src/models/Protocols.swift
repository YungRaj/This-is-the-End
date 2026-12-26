//
//  Protocols.swift
//  This is the End
//

import Foundation

protocol MovingObject: AnyObject {
    func action()
    func move()
    func attack()
    func moveAndAttack()
    func jump()
    func death()
}

extension MovingObject {
    func move() {}
    func attack() {}
    func moveAndAttack() {}
    func jump() {}
    func death() {}
}

protocol CollectableItem: AnyObject {
    func activate()
}

protocol BulletDelegate: AnyObject {
    func removeBullet(_ bullet: Bullet)
}
