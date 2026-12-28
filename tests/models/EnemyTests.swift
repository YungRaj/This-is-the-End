//
//  EnemyTests.swift
//  This is the End
//

import SpriteKit
import XCTest
@testable import AppLib

final class EnemyTests: XCTestCase {
    func testEnemyAILedgeTurnAndDamage() {
        var grid = TileGrid(width: 10, height: 6)
        grid.setTile(.platform, col: 4, row: 0)
        grid.setTile(.platform, col: 5, row: 0)

        let enemy = Enemy(kind: .taserBot, size: CGSize(width: 40, height: 40))
        enemy.facing = -1
        enemy.canAttack = false
        let tileSize = CGSize(width: 50, height: 20)
        let origin = CGPoint.zero
        enemy.position = CGPoint(x: 4.5 * tileSize.width, y: 1.5 * tileSize.height + 10)

        let player = Player()
        player.position = CGPoint(x: 0, y: 500)

        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.facing, 1)

        XCTAssertFalse(enemy.takeDamage(1))
        XCTAssertEqual(enemy.health, 1)
        XCTAssertTrue(enemy.takeDamage(1))
        XCTAssertEqual(enemy.state, .dead)
    }

    func testEnemyAIOffScreenSleepTelegraphAndStun() {
        var grid = TileGrid(width: 20, height: 6)
        for c in 0..<20 { grid.setTile(.platform, col: c, row: 0) }

        let tileSize = CGSize(width: 50, height: 20)
        let origin = CGPoint.zero
        let enemy = Enemy(kind: .missileBot, size: CGSize(width: 40, height: 40))
        enemy.position = CGPoint(x: 10.5 * tileSize.width, y: 1.5 * tileSize.height + 10)
        enemy.attackTimer = 0

        let player = Player()
        player.position = CGPoint(x: 0.5 * tileSize.width, y: enemy.position.y)
        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.state, .idle)

        player.position = CGPoint(x: 7.5 * tileSize.width, y: enemy.position.y)
        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.state, .telegraph)
        XCTAssertEqual(enemy.facing, -1)
        XCTAssertEqual(enemy.xScale, 1.0)

        player.position = CGPoint(x: 13.5 * tileSize.width, y: enemy.position.y)
        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.facing, 1)
        XCTAssertEqual(enemy.xScale, -1.0)

        XCTAssertFalse(enemy.takeDamage(1, fromX: player.position.x))
        XCTAssertEqual(enemy.state, .stunned)
        XCTAssertEqual(enemy.health, 2)
    }

    func testEnemyPatrolsSmoothlyWithoutOscillatingOnFlatPlatform() {
        var grid = TileGrid(width: 20, height: 8)
        for c in 0..<20 { grid.setTile(.platform, col: c, row: 0) }

        let tileSize = CGSize(width: 140, height: 25)
        let origin = CGPoint.zero
        let enemy = Enemy(kind: .taserBot, size: CGSize(width: 170, height: 80))
        enemy.canAttack = false
        enemy.facing = -1
        enemy.position = CGPoint(x: 8.5 * tileSize.width, y: tileSize.height + enemy.size.height * 0.425)

        let player = Player()
        player.position = CGPoint(x: 2.0 * tileSize.width, y: enemy.position.y)

        for _ in 0..<10 {
            enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
            XCTAssertEqual(enemy.facing, -1, "Enemy should patrol smoothly left without mistaking the floor for a wall")
            XCTAssertEqual(enemy.xScale, 1.0)
        }
    }

    func testVillainVMoveSetsGrowEachWorldAndBossHPScales() {
        var previous = 0
        for world in 1...GameLevel.finalWorld {
            let moves = Enemy.bossMoves(for: world)
            XCTAssertFalse(moves.isEmpty)
            if world == GameLevel.finalWorld {
                XCTAssertGreaterThanOrEqual(moves.count, previous, "Final boss should use the biggest move set")
            }
            previous = max(previous, moves.count)
        }
        let boss = Enemy(kind: .bossV, size: CGSize(width: 60, height: 100))
        boss.configureBoss(world: 7)
        XCTAssertGreaterThan(boss.maxHP, EnemySpec.spec(for: .bossV).maxHealth)
        XCTAssertEqual(boss.health, boss.maxHP)
    }

    func testEveryEnemyKindHasArtBundled() {
        for kind in EnemyKind.allCases {
            let spec = EnemySpec.spec(for: kind)
            for name in [spec.standTexture] + spec.walkTextures + spec.fireTextures {
                let base = (name as NSString).deletingPathExtension
                XCTAssertNotNil(
                    Bundle.main.path(forResource: base, ofType: "png") ?? Bundle(for: Enemy.self).path(forResource: base, ofType: "png"),
                    "Missing texture \(name) for \(kind)"
                )
            }
        }
    }

    func testWorldThemedEnemiesAppearInTheirHomeWorlds() {
        let expectedByWorld: [(Int, EnemyKind)] = [
            (1, .riotEnforcer),
            (2, .cryoSniper),
            (3, .duneScorpion),
            (4, .sporeStalker),
            (5, .lavaBat),
            (6, .bioBrute),
            (7, .astroMecha),
        ]
        for (world, kind) in expectedByWorld {
            let spawns = (1...3).flatMap { GameLevel.load(world: world, level: $0).enemySpawns }
            XCTAssertTrue(
                spawns.contains(where: { $0.kind == kind }),
                "Expected \(kind) to appear in World \(world)"
            )
            let spec = EnemySpec.spec(for: kind)
            XCTAssertGreaterThan(spec.maxHealth, 0)
            XCTAssertGreaterThan(spec.heightScreenFraction, 0)
        }
    }
}
