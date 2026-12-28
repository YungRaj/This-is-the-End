//
//  BulletTests.swift
//  This is the End
//

import SpriteKit
import XCTest
@testable import AppLib

final class BulletTests: XCTestCase {
    func testBulletShootVelocityAndExplodeNotifiesDelegate() {
        final class SpyBulletDelegate: BulletDelegate {
            var removed: [Bullet] = []
            func removeBullet(_ bullet: Bullet) { removed.append(bullet) }
        }

        let spy = SpyBulletDelegate()
        let parent = SKNode()
        let bullet = Bullet(name: "player_bullet", size: CGSize(width: 20, height: 10), isEnemyBullet: false, damage: 2)
        bullet.delegate = spy
        parent.addChild(bullet)

        XCTAssertFalse(bullet.isEnemyBullet)
        XCTAssertEqual(bullet.damage, 2)
        XCTAssertEqual(bullet.physicsBody?.affectedByGravity, false)

        bullet.shoot(at: CGPoint(x: 100, y: 50), direction: -1, speed: 300)
        XCTAssertEqual(bullet.position, CGPoint(x: 100, y: 50))
        XCTAssertEqual(bullet.physicsBody?.velocity.dx ?? 0, -300, accuracy: 0.01)
        XCTAssertEqual(bullet.physicsBody?.velocity.dy ?? 0, 0, accuracy: 0.01)

        bullet.explode()
        XCTAssertNil(bullet.parent)
        XCTAssertEqual(spy.removed.count, 1)
    }
}
