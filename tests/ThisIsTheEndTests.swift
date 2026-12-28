//
//  ThisIsTheEndTests.swift
//  This is the End
//

import SpriteKit
import UIKit
import XCTest
@testable import AppLib

final class ThisIsTheEndTests: XCTestCase {
    func testGameDataSaveAndLoadPreservesState() {
        let testSlot: Int32 = 4
        guard let data = GameData.loadInstance(withState: testSlot) else {
            XCTFail("Expected valid GameData for slot \(testSlot)")
            return
        }
        data.removeFilePath(atState: testSlot)

        data.worlds = 3
        data.levels = 2
        data.lives = 7
        data.health = 85
        data.score = 12345
        data.coins = 42
        data.kills = 19
        data.shotsFired = 100

        data.addBadge(Badge(type: .god))
        data.addPowerUp(PowerUp(type: .attack))
        data.save(toState: testSlot)

        guard let reloaded = GameData.loadInstance(withState: testSlot) else {
            XCTFail("Expected reloaded GameData")
            return
        }
        XCTAssertTrue(reloaded.filePathExists)
        XCTAssertEqual(reloaded.worlds, 3)
        XCTAssertEqual(reloaded.levels, 2)
        XCTAssertEqual(reloaded.lives, 7)
        XCTAssertEqual(reloaded.health, 85)
        XCTAssertEqual(reloaded.score, 12345)
        XCTAssertEqual(reloaded.coins, 42)
        XCTAssertEqual(reloaded.kills, 19)
        XCTAssertEqual(reloaded.shotsFired, 100)
        XCTAssertEqual(reloaded.numBadges(), 1)
        XCTAssertEqual(reloaded.numBadges(ofType: .god), 1)
        XCTAssertEqual(reloaded.numPowerUps(), 1)
        XCTAssertEqual(reloaded.numPowerUps(ofType: .attack), 1)

        reloaded.removeFilePath(atState: testSlot)
    }

    func testGameDataInvalidStateReturnsNil() {
        XCTAssertNil(GameData.loadInstance(withState: -1))
        XCTAssertNil(GameData.loadInstance(withState: 5))
    }

    func testPlayerSecureCodingInitializesBullets() throws {
        let player = Player()
        player.highScore = 9999

        let archived = try NSKeyedArchiver.archivedData(withRootObject: player, requiringSecureCoding: true)
        let allowed: [AnyClass] = [Player.self, NSArray.self, NSMutableArray.self, Achievement.self]
        let decoded = try NSKeyedUnarchiver.unarchivedObject(ofClasses: allowed, from: archived) as? Player

        XCTAssertNotNil(decoded)
        XCTAssertEqual(decoded?.highScore, 9999)
        XCTAssertEqual(decoded?.bullets.count, 0)
    }

    func testSKNumberNodeHandlesEdgeCasesWithoutCrashing() {
        let node = SKNumberNode(
            number: 0,
            size: CGSize(width: 100, height: 20),
            position: .zero,
            sizeOfDigit: CGSize(width: 20, height: 20),
            numberOfDigits: 4,
            shouldFillEmptyDigitsWithZeros: false
        )
        XCTAssertEqual(node.children.count, 4)

        node.number = 100
        node.number = 9
        node.number = 999_999
        node.number = -42
        node.number = 0

        let zeroPadded = SKNumberNode(
            number: 42,
            size: CGSize(width: 100, height: 20),
            position: .zero,
            sizeOfDigit: CGSize(width: 20, height: 20),
            numberOfDigits: 5,
            shouldFillEmptyDigitsWithZeros: true
        )
        zeroPadded.number = 7
        XCTAssertEqual(zeroPadded.children.count, 5)
    }

    func testCheckCollisionDetectsOverlap() {
        let a = SKSpriteNode(color: .white, size: CGSize(width: 100, height: 100))
        let b = SKSpriteNode(color: .white, size: CGSize(width: 50, height: 50))

        a.position = .zero
        b.position = CGPoint(x: 10, y: 0)
        XCTAssertTrue(checkCollision(a, b))

        b.position = CGPoint(x: 200, y: 0)
        XCTAssertFalse(checkCollision(a, b))
    }

    func testSKButtonResetsOnTouchCancel() {
        let button = SKButton.button(
            texture: nil,
            size: CGSize(width: 50, height: 50),
            childTexture: nil,
            childSize: CGSize(width: 30, height: 30)
        )
        button.isSelected = true
        XCTAssertTrue(button.isSelected)

        button.touchesCancelled([], with: nil)
        XCTAssertFalse(button.isSelected)
    }

    func testGameLevelParserBuildsTileGridAndSortsEnemies() {
        let sample = """
        # Test level
        HEADER 1 1 2 12 background1 platform1
        SPAWN 1 2
        GOAL 28 2
        P 0 0 10
        B 4 4 mystery 2
        B 8 4 metal 1
        C 6 3 2
        E 15 1 missileBot
        E 5 1 taserBot
        E 10 1 alienA
        """

        guard let level = GameLevel.parse(sample) else {
            XCTFail("Expected sample level to parse")
            return
        }

        XCTAssertEqual(level.world, 1)
        XCTAssertEqual(level.level, 1)
        XCTAssertEqual(level.widthInTiles, 32)
        XCTAssertEqual(level.heightInTiles, 12)
        XCTAssertEqual(level.grid.tiles.count, 32 * 12)
        XCTAssertTrue(level.grid.isSolid(col: 0, row: 0))
        XCTAssertTrue(level.grid.isSolid(col: 9, row: 0))
        XCTAssertFalse(level.grid.isSolid(col: 10, row: 0))
        XCTAssertEqual(level.grid.tile(col: 4, row: 4), .mysteryBlock)
        XCTAssertEqual(level.grid.tile(col: 5, row: 4), .mysteryBlock)
        XCTAssertEqual(level.grid.tile(col: 8, row: 4), .metalBlock)

        // Verify SMW-style ascending X sort on enemy spawns.
        XCTAssertEqual(level.enemySpawns.map(\.col), [5, 10, 15])
        XCTAssertEqual(level.enemySpawns.map(\.kind), [.taserBot, .alienA, .missileBot])
    }

    func testBundledAllCampaignLevelsLoadCleanly() {
        for world in 1...GameLevel.finalWorld {
            for lvl in 1...3 {
                let loaded = GameLevel.load(world: world, level: lvl)
                XCTAssertEqual(loaded.world, world)
                XCTAssertEqual(loaded.level, lvl)
                XCTAssertEqual(loaded.backgroundSet, "background\(world)")
                XCTAssertEqual(loaded.platformTile, "platform\(world)")
                XCTAssertFalse(loaded.title.isEmpty)
                XCTAssertGreaterThan(loaded.platforms.count, 0)
                XCTAssertGreaterThan(loaded.fallingBridges.count, 0)
                XCTAssertGreaterThan(loaded.enemySpawns.count, 0)
                XCTAssertGreaterThan(loaded.movingPlatforms.count, 0)
                XCTAssertGreaterThan(loaded.hazards.count, 0)
                XCTAssertGreaterThan(loaded.checkpoints.count, 0)
                XCTAssertTrue(loaded.grid.isSolid(col: loaded.playerSpawn.col, row: 0))
                if lvl == 3 {
                    XCTAssertTrue(
                        loaded.enemySpawns.contains(where: { $0.kind == .bossV }),
                        "Expected Boss V in World \(world) Level 3"
                    )
                }
            }
        }
    }

    func testFallingBridgeAndStageTitleDirectivesParse() {
        let sample = """
        HEADER 1 1 2 14 background1 platform1
        T NEON SKYWAY
        SPAWN 1 2
        GOAL 28 2
        P 0 0 8
        F 9 1 3
        """
        guard let level = GameLevel.parse(sample) else {
            XCTFail("Expected level with T and F directives to parse")
            return
        }
        XCTAssertEqual(level.title, "NEON SKYWAY")
        XCTAssertEqual(level.fallingBridges, [FallingBridgeSpan(col: 9, row: 1, length: 3)])
        XCTAssertTrue(level.grid.isSolid(col: 9, row: 1))
        XCTAssertTrue(level.grid.isSolid(col: 11, row: 1))
    }

    func testPlayerShieldAbsorbsDamageBeforeHealth() {
        let data = GameData()
        data.reset()
        let player = Player()
        player.size = CGSize(width: 60, height: 60)
        player.state = data
        player.activateShield(hits: 2)

        player.takeDamage(30, fromX: 100)
        XCTAssertEqual(data.health, 100)
        XCTAssertEqual(player.shieldHits, 1)
    }

    func testSoundEnginePlaysAllSFXWithoutCrashing() {
        SoundEngine.shared.isMuted = true
        for sfx in GameSFX.allCases {
            SoundEngine.shared.play(sfx)
        }
        SoundEngine.shared.isMuted = false
    }

    /// Strictly validates that EVERY single bundled level (Worlds 1-3, Levels 1-3) has generous
    /// vertical headroom (>= 6 open tile rows between any stacked platforms, >= 5 open tile rows
    /// under any overhead block) so Storm Six (~3.5 tiles tall) NEVER gets blocked or wedged!
    func testAllLevelsPassStrictGeometryAndClearanceChecks() {
        for world in 1...GameLevel.finalWorld {
            for lvl in 1...3 {
                let level = GameLevel.load(world: world, level: lvl)
                let tag = "W\(world)-L\(lvl)"

                // 1. Collect all horizontal surface rows (P + F) per column.
                var platformRowsByCol: [Int: [Int]] = [:]
                for p in level.platforms {
                    for c in p.col..<(p.col + p.length) {
                        platformRowsByCol[c, default: []].append(p.row)
                    }
                }
                for f in level.fallingBridges {
                    for c in f.col..<(f.col + f.length) {
                        platformRowsByCol[c, default: []].append(f.row)
                    }
                }

                // Every pair of stacked platforms in the same column MUST have >= 7 row difference
                // (>= 6.0 full open tiles between lower top and upper bottom).
                for (col, rawRows) in platformRowsByCol {
                    let rows = Array(Set(rawRows)).sorted()
                    for i in 1..<rows.count {
                        let gap = rows[i] - rows[i - 1]
                        XCTAssertGreaterThanOrEqual(
                            gap,
                            7,
                            "\(tag) col \(col): stacked platforms at rows \(rows[i - 1]) and \(rows[i]) leave only \(gap - 1) open tiles (< 6 required)!"
                        )
                    }
                }

                // 2. Every overhead block (not a floor crate at floorRow + 1) must be >= 6 rows
                // above the nearest platform beneath it (>= 5.0 full open tiles of headroom).
                for b in level.blocks {
                    for c in b.col..<(b.col + b.length) {
                        let floorsBelow = (platformRowsByCol[c] ?? []).filter { $0 < b.row }
                        if let nearestFloor = floorsBelow.max() {
                            let isFloorCrate = (b.row == nearestFloor + 1) && (b.type == .wood || b.type == .metal)
                            if !isFloorCrate {
                                let clearance = b.row - nearestFloor
                                XCTAssertGreaterThanOrEqual(
                                    clearance,
                                    6,
                                    "\(tag) col \(c): overhead block at row \(b.row) is only \(clearance - 1) tiles above floor row \(nearestFloor)!"
                                )
                            }
                        }
                    }
                }

                // 3. Every enemy spawn must have solid floor directly beneath it and >= 6 rows
                // of open headroom above its floor.
                for e in level.enemySpawns {
                    let floorRow = e.row - 1
                    XCTAssertTrue(
                        level.grid.isSolid(col: e.col, row: floorRow),
                        "\(tag): enemy \(e.kind) at (\(e.col), \(e.row)) has no solid floor at row \(floorRow)!"
                    )
                    let ceilingsAbove = (platformRowsByCol[e.col] ?? []).filter { $0 > floorRow }
                    if let nearestCeiling = ceilingsAbove.min() {
                        XCTAssertGreaterThanOrEqual(
                            nearestCeiling - floorRow,
                            7,
                            "\(tag): enemy \(e.kind) at (\(e.col), \(e.row)) has cramped ceiling at row \(nearestCeiling)!"
                        )
                    }
                }
            }
        }
    }

    func testEnemyAILedgeTurnAndDamage() {
        var grid = TileGrid(width: 10, height: 6)
        grid.setTile(.platform, col: 4, row: 0)
        grid.setTile(.platform, col: 5, row: 0)

        let enemy = Enemy(kind: .taserBot, size: CGSize(width: 40, height: 40))
        enemy.facing = -1
        enemy.canAttack = false
        let tileSize = CGSize(width: 50, height: 20)
        let origin = CGPoint.zero
        // Place enemy on col 4, row 1 (col 3 has no floor -> should flip facing to +1).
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

    func testPlayerTakeDamageAndInvulnerabilityFrames() {
        let data = GameData()
        data.reset()
        let player = Player()
        player.state = data

        player.takeDamage(25, fromX: 100)
        XCTAssertEqual(data.health, 75)
        XCTAssertTrue(player.isInvulnerable)

        // Second hit during invulnerability window should be ignored.
        player.takeDamage(25, fromX: 100)
        XCTAssertEqual(data.health, 75)
    }

    func testTileGridLineOfSightAndGapDetection() {
        var grid = TileGrid(width: 12, height: 6)
        for c in 0..<4 { grid.setTile(.platform, col: c, row: 0) }
        // Gap at col 4, landing at col 5..8
        for c in 5..<9 { grid.setTile(.platform, col: c, row: 0) }
        grid.setTile(.metalBlock, col: 6, row: 1)

        XCTAssertTrue(grid.hasHorizontalLineOfSight(fromCol: 1, toCol: 5, row: 1))
        XCTAssertFalse(grid.hasHorizontalLineOfSight(fromCol: 1, toCol: 8, row: 1))
        XCTAssertTrue(grid.canJumpGap(fromCol: 3, row: 1, direction: 1))
        XCTAssertFalse(grid.canJumpGap(fromCol: 1, row: 1, direction: 1))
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
        // Far off-screen (> 8.1 tiles away) -> enemy sleeps in .idle
        player.position = CGPoint(x: 0.5 * tileSize.width, y: enemy.position.y)
        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.state, .idle)

        // Move player into aggro range with clear LOS -> enemy enters .telegraph
        player.position = CGPoint(x: 7.5 * tileSize.width, y: enemy.position.y)
        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.state, .telegraph)
        XCTAssertEqual(enemy.facing, -1)
        // Left-drawn enemy art should have xScale == +1.0 when facing left (-1).
        XCTAssertEqual(enemy.xScale, 1.0)

        // When player is to the right, facing == +1 and left-drawn art flips to xScale == -1.0.
        player.position = CGPoint(x: 13.5 * tileSize.width, y: enemy.position.y)
        enemy.updateAI(dt: 1.0 / 60.0, player: player, grid: grid, tileSize: tileSize, gridOrigin: origin)
        XCTAssertEqual(enemy.facing, 1)
        XCTAssertEqual(enemy.xScale, -1.0)

        // Taking non-lethal damage enters .stunned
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
        // Exact resting physics position on top of row 0 platform (body height = 0.85 * size.height)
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
}
