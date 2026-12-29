//
//  GameLevelTests.swift
//  This is the End
//

import XCTest
@testable import AppLib

final class GameLevelTests: XCTestCase {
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

        // Verify ascending X sort on enemy spawns.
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

    /// Strictly validates that EVERY single bundled level (Worlds 1-7, Levels 1-3) has generous
    /// vertical headroom (>= 6 open tile rows between any stacked platforms, >= 5 open tile rows
    /// under any overhead block) so Storm Six (~3.5 tiles tall) NEVER gets blocked or wedged.
    func testAllLevelsPassStrictGeometryAndClearanceChecks() {
        for world in 1...GameLevel.finalWorld {
            for lvl in 1...3 {
                let level = GameLevel.load(world: world, level: lvl)
                let tag = "W\(world)-L\(lvl)"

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

    func testTileGridLineOfSightAndGapDetection() {
        var grid = TileGrid(width: 12, height: 6)
        for c in 0..<4 { grid.setTile(.platform, col: c, row: 0) }
        for c in 5..<9 { grid.setTile(.platform, col: c, row: 0) }
        grid.setTile(.metalBlock, col: 6, row: 1)

        XCTAssertTrue(grid.hasHorizontalLineOfSight(fromCol: 1, toCol: 5, row: 1))
        XCTAssertFalse(grid.hasHorizontalLineOfSight(fromCol: 1, toCol: 8, row: 1))
        XCTAssertTrue(grid.canJumpGap(fromCol: 3, row: 1, direction: 1))
        XCTAssertFalse(grid.canJumpGap(fromCol: 1, row: 1, direction: 1))
    }

    func testSlopesAndStepsDirectivesParseAndPopulateGrid() {
        let sample = """
        HEADER 2 1 2 14 background2 platform2
        T SLOPE TEST
        SPAWN 1 2
        GOAL 28 2
        P 0 0 5
        S 5 0 2 3
        P 8 2 2
        S 10 2 0 2
        ST 14 1 3 1 2
        """
        guard let level = GameLevel.parse(sample) else {
            XCTFail("Expected level with S and ST directives to parse")
            return
        }
        XCTAssertEqual(level.slopes, [
            SlopeSpan(col: 5, startRow: 0, endRow: 2, length: 3),
            SlopeSpan(col: 10, startRow: 2, endRow: 0, length: 2),
        ])
        XCTAssertEqual(level.steps, [
            StepSpan(col: 14, startRow: 1, stepCount: 3, stepDeltaRow: 1, treadWidth: 2),
        ])
        XCTAssertTrue(level.grid.isSolid(col: 5, row: 0))
        XCTAssertTrue(level.grid.isSolid(col: 11, row: 0))
        XCTAssertTrue(level.grid.isSolid(col: 14, row: 1))
        XCTAssertTrue(level.grid.isSolid(col: 16, row: 2))
        XCTAssertTrue(level.grid.isSolid(col: 18, row: 3))
    }

    func testEveryCampaignWorldIncludesSlopedOrSteppedTerrain() {
        for world in 1...GameLevel.finalWorld {
            let levels = (1...3).map { GameLevel.load(world: world, level: $0) }
            let hasSlopesOrSteps = levels.contains { !$0.slopes.isEmpty || !$0.steps.isEmpty }
            XCTAssertTrue(hasSlopesOrSteps, "Expected World \(world) to feature slopes or stepped terrain")
        }
    }
}
