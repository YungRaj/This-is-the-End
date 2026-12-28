//
//  GameLevel.swift
//  This is the End
//

import Foundation

/// Single-byte tile identifier stored in ``TileGrid`` for `O(1)` collision and AI ledge checks.
enum TileKind: UInt8 {
    /// Empty air (non-solid).
    case empty = 0
    /// Solid terrain platform tile.
    case platform = 1
    /// Interactive mystery block (`?`).
    case mysteryBlock = 2
    /// Solid wooden block.
    case woodBlock = 3
    /// Solid reinforced metal block.
    case metalBlock = 4
    /// Interactive coin-dispensing block.
    case coinBlock = 5

    /// `true` if this tile blocks movement and supports standing characters.
    @inline(__always)
    var isSolid: Bool {
        self != .empty
    }
}

/// Compact row-major `ContiguousArray<UInt8>` collision map decoded from a `.level` object stream.
///
/// Compact 16-bit WRAM-style tile map: a `64 × 12` level consumes only `768` bytes of RAM
/// and supports `O(1)` wall, floor, and ledge queries for physics and Enemy AI.
struct TileGrid {
    /// Width of the level in tile columns.
    let width: Int
    /// Height of the level in tile rows.
    let height: Int
    /// Contiguous row-major byte storage (`index = row * width + col`).
    private(set) var tiles: ContiguousArray<UInt8>

    /// Allocates an empty (`TileKind.empty`) tile grid of `width × height` cells.
    init(width: Int, height: Int) {
        self.width = max(1, width)
        self.height = max(1, height)
        self.tiles = ContiguousArray<UInt8>(repeating: TileKind.empty.rawValue, count: self.width * self.height)
    }

    /// Returns the ``TileKind`` at `(col, row)`, or `.empty` if out of bounds.
    @inline(__always)
    func tile(col: Int, row: Int) -> TileKind {
        guard col >= 0, col < width, row >= 0, row < height else {
            return .empty
        }
        return TileKind(rawValue: tiles[row * width + col]) ?? .empty
    }

    /// Returns `true` if `(col, row)` is within bounds and contains a solid tile.
    @inline(__always)
    func isSolid(col: Int, row: Int) -> Bool {
        tile(col: col, row: row).isSolid
    }

    /// Writes `kind` into `(col, row)` if within bounds.
    @inline(__always)
    mutating func setTile(_ kind: TileKind, col: Int, row: Int) {
        guard col >= 0, col < width, row >= 0, row < height else { return }
        tiles[row * width + col] = kind.rawValue
    }

    /// Checks whether a horizontal ray at `row` between `fromCol` and `toCol` is unobstructed by solid tiles.
    ///
    /// Runs in `O(|toCol - fromCol|)` directly against the flat `UInt8` tile array with zero allocations.
    func hasHorizontalLineOfSight(fromCol: Int, toCol: Int, row: Int) -> Bool {
        let low = min(fromCol, toCol) + 1
        let high = max(fromCol, toCol)
        guard low < high else { return true }
        for c in low..<high {
            if isSolid(col: c, row: row) {
                return false
            }
        }
        return true
    }

    /// Returns `true` if there is a 1-to-2 tile gap immediately ahead at `(col + dir, row - 1)` with solid
    /// landing ground on the far side, allowing jumper enemies (`alienA`) to leap cleanly across.
    func canJumpGap(fromCol col: Int, row: Int, direction dir: Int) -> Bool {
        guard row > 0 else { return false }
        let nextCol = col + dir
        guard !isSolid(col: nextCol, row: row - 1) else { return false }
        // Check if landing 2 or 3 tiles ahead has solid floor and clear headroom.
        for jumpSpan in 2...3 {
            let landCol = col + dir * jumpSpan
            if isSolid(col: landCol, row: row - 1) && !isSolid(col: landCol, row: row) {
                return true
            }
        }
        return false
    }
}

/// Integer tile coordinate `(col, row)` within a ``GameLevel``.
struct TileCoord: Equatable {
    let col: Int
    let row: Int
}

/// A run-length terrain platform span (`P <col> <row> <length>`).
struct PlatformSpan: Equatable {
    let col: Int
    let row: Int
    let length: Int
}

/// A run-length interactive block span (`B <col> <row> <type> [length]`).
struct BlockSpan: Equatable {
    let col: Int
    let row: Int
    let type: BlockType
    let length: Int
}

/// A run-length collectible coin span (`C <col> <row> [length]`).
struct CoinSpan: Equatable {
    let col: Int
    let row: Int
    let length: Int
}

/// A moving hover platform (`M <col> <row> <length> <dxTiles> <dyTiles> <periodSec>`).
struct MovingPlatformDef: Equatable {
    let col: Int
    let row: Int
    let length: Int
    let dxTiles: CGFloat
    let dyTiles: CGFloat
    let period: TimeInterval
}

/// A floor hazard spike span (`H <col> <row> [length]`).
struct HazardSpan: Equatable {
    let col: Int
    let row: Int
    let length: Int
}

/// A crumbling / falling bridge span (`F <col> <row> [length]`) that shakes and drops when stepped on.
struct FallingBridgeSpan: Equatable {
    let col: Int
    let row: Int
    let length: Int
}

/// A sloped ramp / incline / decline (`S <col> <startRow> <endRow> <length>`).
///
/// Ramps linearly from the top of `startRow` at the left edge of `col` to the top of `endRow`
/// at the right edge of `col + length - 1`. Use `endRow > startRow` for an incline and
/// `endRow < startRow` for a decline.
struct SlopeSpan: Equatable {
    let col: Int
    let startRow: Int
    let endRow: Int
    let length: Int
}

/// A terraced staircase run (`ST <col> <startRow> <stepCount> <stepDeltaRow> [treadWidth=1]`).
///
/// Generates `stepCount` contiguous steps advancing right by `treadWidth` tiles and shifting
/// vertically by `stepDeltaRow` rows per step (`+1` ascending, `-1` descending).
struct StepSpan: Equatable {
    let col: Int
    let startRow: Int
    let stepCount: Int
    let stepDeltaRow: Int
    let treadWidth: Int
}

/// Supported enemy archetypes in `.level` sprite tables.
enum EnemyKind: String, CaseIterable {
    case taserBot
    case missileBot
    case alienA
    case bossV
    // World 1 — Neon City
    /// Police surveillance drone that hovers on a sine wave and dive-bombs the player.
    case securityDrone
    /// Rooftop security gun that fires 3-shot bursts down long corridors.
    case sentryTurret
    // World 2 — Frozen Peaks
    /// Snow beast that hops toward the player in big arcs.
    case frostYeti
    /// Icicle-shelled crawler: stomping it hurts, so it must be shot.
    case iceCrawler
    // World 3 — Desert
    /// Scavenger bird that circles overhead, then swoops at the player.
    case desertVulture
    /// Lurks under the sand and erupts when the player walks over it.
    case sandWorm
    // World 4 — Forest Outpost
    /// Camouflaged sniper behind sandbags: long-range, slow, powerful single shots.
    case camoSniper
    /// Mutant forest hornet that buzzes overhead and dives stinger-first.
    case giantHornet
    // World 5 — Mars Mining Colony
    /// Molten, magma-spiked crawler: stomping it burns, so it must be shot.
    case magmaCrawler
    /// Heavy drill-armed mining mech that lobs missiles.
    case miningMech
    // World 6 — Orbital Station
    /// Armored cyborg trooper firing 2-shot plasma bursts.
    case cyborgTrooper
    /// Floating security orb that charges its laser eye and rams the player.
    case sentinelOrb
    // World 7 — The Moon
    /// Lanky moon alien that bounds across craters in huge low-gravity leaps.
    case lunarHopper
    /// Armored worm that erupts out of moon dust.
    case craterWorm
    // Celestial sky-stalkers
    /// World 3 desert sky-stalker that hovers overhead and swoops in a fiery U-arc.
    case angrySun
    /// World 7 lunar sky-stalker that hovers overhead and swoops in a blazing crescent arc.
    case angryMoon
    // Expanded world-themed enemies (1 per world)
    /// World 1 heavy cyberpunk riot-shield officer marching forward and firing stun bolts.
    case riotEnforcer
    /// World 2 snow-camo arctic sniper firing fast 2-shot icy bursts down long ledges.
    case cryoSniper
    /// World 3 armored desert scorpion with a spiked tail that fires plasma stinger bolts.
    case duneScorpion
    /// World 4 bioluminescent carnivorous jungle plant spitting toxic spore bursts.
    case sporeStalker
    /// World 5 molten-veined volcanic cavern bat that swoops and dive-bombs.
    case lavaBat
    /// World 6 hulking cyber-mutant juggernaut that leaps in crushing arcs.
    case bioBrute
    /// World 7 NASA-styled lunar plasma walker mech firing 2-shot plasma volleys.
    case astroMecha
}

/// Entry in the `x`-sorted enemy spawn table (`E <col> <row> <kind>`).
struct EnemySpawn: Equatable {
    let col: Int
    let row: Int
    let kind: EnemyKind
}

/// Parsed SNES-style level definition containing header metadata, an `O(1)` ``TileGrid``,
/// run-length object spans, and an `x`-sorted ``enemySpawns`` table for camera-window streaming.
final class GameLevel: NSObject {
    /// 1-based world index.
    let world: Int
    /// 1-based level index within ``world``.
    let level: Int
    /// Stage display title decoded from `T <title>` (e.g., `"NEON OUTSKIRTS"`).
    let title: String
    /// Number of 16-tile screens spanning this level.
    let screens: Int
    /// 3-panel background prefix (e.g., `"background1"`).
    let backgroundSet: String
    /// Platform tile texture name (e.g., `"platform1"`).
    let platformTile: String
    /// Storm Six's starting tile coordinate.
    let playerSpawn: TileCoord
    /// Exit portal tile coordinate.
    let goal: TileCoord
    /// Flat `UInt8` collision map for `O(1)` physics and AI lookups (mutable when wood crates shatter).
    var grid: TileGrid
    /// Platform spans decoded from `P` directives.
    let platforms: [PlatformSpan]
    /// Block spans decoded from `B` directives.
    let blocks: [BlockSpan]
    /// Coin spans decoded from `C` directives.
    let coins: [CoinSpan]
    /// Moving platforms decoded from `M` directives.
    let movingPlatforms: [MovingPlatformDef]
    /// Floor hazard spans decoded from `H` directives.
    let hazards: [HazardSpan]
    /// Crumbling / falling bridge spans decoded from `F` directives.
    let fallingBridges: [FallingBridgeSpan]
    /// Sloped ramps (inclines & declines) decoded from `S` directives.
    let slopes: [SlopeSpan]
    /// Stepped staircase runs decoded from `ST` directives.
    let steps: [StepSpan]
    /// Optional mid-level checkpoint coordinates decoded from `CHECKPOINT` directives.
    let checkpoints: [TileCoord]
    /// High-launch jump pads decoded from `J` directives.
    let jumpPads: [TileCoord]
    /// Enemy spawn entries pre-sorted by ascending `col` for streaming cursor lookup.
    let enemySpawns: [EnemySpawn]

    /// Total level width in tiles (`screens * 16`).
    var widthInTiles: Int { grid.width }
    /// Total level height in tiles.
    var heightInTiles: Int { grid.height }

    init(
        world: Int,
        level: Int,
        title: String = "",
        screens: Int,
        backgroundSet: String,
        platformTile: String,
        playerSpawn: TileCoord,
        goal: TileCoord,
        grid: TileGrid,
        platforms: [PlatformSpan],
        blocks: [BlockSpan],
        coins: [CoinSpan],
        movingPlatforms: [MovingPlatformDef] = [],
        hazards: [HazardSpan] = [],
        fallingBridges: [FallingBridgeSpan] = [],
        slopes: [SlopeSpan] = [],
        steps: [StepSpan] = [],
        checkpoints: [TileCoord] = [],
        jumpPads: [TileCoord] = [],
        enemySpawns: [EnemySpawn]
    ) {
        self.world = world
        self.level = level
        self.title = title.isEmpty ? "WORLD \(world)-\(level)" : title
        self.screens = screens
        self.backgroundSet = backgroundSet
        self.platformTile = platformTile
        self.playerSpawn = playerSpawn
        self.goal = goal
        self.grid = grid
        self.platforms = platforms
        self.blocks = blocks
        self.coins = coins
        self.movingPlatforms = movingPlatforms
        self.hazards = hazards
        self.fallingBridges = fallingBridges
        self.slopes = slopes
        self.steps = steps
        self.checkpoints = checkpoints
        self.jumpPads = jumpPads
        self.enemySpawns = enemySpawns
        super.init()
    }

    /// Number of worlds in the campaign (each has 3 levels; level 3 is a Villain V boss arena).
    static let finalWorld = 7

    /// Loads `w<world>_l<level>.level` from `Bundle.main`, falling back to `w1_l1.level` if missing.
    /// - Parameters:
    ///   - world: 1-based world number.
    ///   - level: 1-based level number.
    /// - Returns: A parsed ``GameLevel`` instance.
    static func load(world: Int, level: Int) -> GameLevel {
        let primaryName = "w\(world)_l\(level)"
        if let path = Bundle.main.path(forResource: primaryName, ofType: "level"),
           let text = try? String(contentsOfFile: path, encoding: .utf8),
           let parsed = parse(text) {
            return parsed
        }
        if let fallbackPath = Bundle.main.path(forResource: "w1_l1", ofType: "level"),
           let text = try? String(contentsOfFile: fallbackPath, encoding: .utf8),
           let parsed = parse(text) {
            return parsed
        }
        return makeDefaultFallback(world: world, level: level)
    }

    /// Parses a `.level` object-stream string into a ``GameLevel`` with its rasterized ``TileGrid``
    /// and `x`-sorted ``enemySpawns`` table.
    /// - Parameter text: UTF-8 text contents of a `.level` file.
    /// - Returns: A parsed ``GameLevel``, or `nil` if the `HEADER` directive is missing or invalid.
    static func parse(_ text: String) -> GameLevel? {
        var world = 1
        var level = 1
        var title = ""
        var screens = 4
        var height = 12
        var backgroundSet = "background1"
        var platformTile = "platform1"
        var hasHeader = false

        var playerSpawn = TileCoord(col: 1, row: 2)
        var goal = TileCoord(col: 60, row: 2)
        var platforms: [PlatformSpan] = []
        var blocks: [BlockSpan] = []
        var coins: [CoinSpan] = []
        var movingPlatforms: [MovingPlatformDef] = []
        var hazards: [HazardSpan] = []
        var fallingBridges: [FallingBridgeSpan] = []
        var slopes: [SlopeSpan] = []
        var steps: [StepSpan] = []
        var checkpoints: [TileCoord] = []
        var jumpPads: [TileCoord] = []
        var enemies: [EnemySpawn] = []

        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }

            let parts = line.split(whereSeparator: \.isWhitespace).map(String.init)
            guard let cmd = parts.first else { continue }

            switch cmd {
            case "HEADER":
                guard parts.count >= 7,
                      let w = Int(parts[1]),
                      let l = Int(parts[2]),
                      let s = Int(parts[3]), s > 0,
                      let h = Int(parts[4]), h > 0 else { continue }
                world = w
                level = l
                screens = s
                height = h
                backgroundSet = parts[5]
                platformTile = parts[6]
                hasHeader = true

            case "SPAWN":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    playerSpawn = TileCoord(col: col, row: row)
                }

            case "GOAL":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    goal = TileCoord(col: col, row: row)
                }

            case "P":
                if parts.count >= 4,
                   let col = Int(parts[1]),
                   let row = Int(parts[2]),
                   let len = Int(parts[3]), len > 0 {
                    platforms.append(PlatformSpan(col: col, row: row, length: len))
                }

            case "B":
                if parts.count >= 4, let col = Int(parts[1]), let row = Int(parts[2]) {
                    let kind = parseBlockType(parts[3])
                    let len = (parts.count >= 5 ? Int(parts[4]) : nil) ?? 1
                    if len > 0 {
                        blocks.append(BlockSpan(col: col, row: row, type: kind, length: len))
                    }
                }

            case "C":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    let len = (parts.count >= 4 ? Int(parts[3]) : nil) ?? 1
                    if len > 0 {
                        coins.append(CoinSpan(col: col, row: row, length: len))
                    }
                }

            case "M":
                if parts.count >= 7,
                   let col = Int(parts[1]),
                   let row = Int(parts[2]),
                   let len = Int(parts[3]), len > 0,
                   let dx = Double(parts[4]),
                   let dy = Double(parts[5]),
                   let period = Double(parts[6]), period > 0 {
                    movingPlatforms.append(MovingPlatformDef(
                        col: col,
                        row: row,
                        length: len,
                        dxTiles: CGFloat(dx),
                        dyTiles: CGFloat(dy),
                        period: period
                    ))
                }

            case "H":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    let len = (parts.count >= 4 ? Int(parts[3]) : nil) ?? 1
                    if len > 0 {
                        hazards.append(HazardSpan(col: col, row: row, length: len))
                    }
                }

            case "T":
                if parts.count >= 2 {
                    title = parts.dropFirst().joined(separator: " ")
                }

            case "F":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    let len = (parts.count >= 4 ? Int(parts[3]) : nil) ?? 1
                    if len > 0 {
                        fallingBridges.append(FallingBridgeSpan(col: col, row: row, length: len))
                    }
                }

            case "S":
                if parts.count >= 5,
                   let col = Int(parts[1]),
                   let startRow = Int(parts[2]),
                   let endRow = Int(parts[3]),
                   let len = Int(parts[4]), len > 0 {
                    slopes.append(SlopeSpan(col: col, startRow: startRow, endRow: endRow, length: len))
                }

            case "ST":
                if parts.count >= 5,
                   let col = Int(parts[1]),
                   let startRow = Int(parts[2]),
                   let stepCount = Int(parts[3]), stepCount > 0,
                   let deltaRow = Int(parts[4]), deltaRow != 0 {
                    let tread = (parts.count >= 6 ? Int(parts[5]) : nil) ?? 1
                    if tread > 0 {
                        steps.append(StepSpan(
                            col: col,
                            startRow: startRow,
                            stepCount: stepCount,
                            stepDeltaRow: deltaRow,
                            treadWidth: tread
                        ))
                    }
                }

            case "CHECKPOINT":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    checkpoints.append(TileCoord(col: col, row: row))
                }

            case "J":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    jumpPads.append(TileCoord(col: col, row: row))
                }

            case "BOSS":
                if parts.count >= 3, let col = Int(parts[1]), let row = Int(parts[2]) {
                    enemies.append(EnemySpawn(col: col, row: row, kind: .bossV))
                }

            case "E":
                if parts.count >= 4,
                   let col = Int(parts[1]),
                   let row = Int(parts[2]),
                   let kind = EnemyKind(rawValue: parts[3]) {
                    enemies.append(EnemySpawn(col: col, row: row, kind: kind))
                }

            default:
                break
            }
        }

        guard hasHeader else { return nil }

        var grid = TileGrid(width: screens * 16, height: height)
        for p in platforms {
            for offset in 0..<p.length {
                grid.setTile(.platform, col: p.col + offset, row: p.row)
            }
        }
        for b in blocks {
            let tileKind = tileKindForBlock(b.type)
            for offset in 0..<b.length {
                grid.setTile(tileKind, col: b.col + offset, row: b.row)
            }
        }

        for f in fallingBridges {
            for offset in 0..<f.length {
                grid.setTile(.platform, col: f.col + offset, row: f.row)
            }
        }

        for s in slopes {
            let baseRow = min(s.startRow, s.endRow)
            for offset in 0..<s.length {
                grid.setTile(.platform, col: s.col + offset, row: baseRow)
            }
        }

        for st in steps {
            for i in 0..<st.stepCount {
                let stepCol = st.col + i * st.treadWidth
                let stepRow = st.startRow + i * st.stepDeltaRow
                for offset in 0..<st.treadWidth {
                    grid.setTile(.platform, col: stepCol + offset, row: stepRow)
                }
            }
        }

        // Pre-sort enemy spawns by ascending x column (classic 16-bit sprite-table convention).
        enemies.sort { $0.col < $1.col }

        return GameLevel(
            world: world,
            level: level,
            title: title,
            screens: screens,
            backgroundSet: backgroundSet,
            platformTile: platformTile,
            playerSpawn: playerSpawn,
            goal: goal,
            grid: grid,
            platforms: platforms,
            blocks: blocks,
            coins: coins,
            movingPlatforms: movingPlatforms,
            hazards: hazards,
            fallingBridges: fallingBridges,
            slopes: slopes,
            steps: steps,
            checkpoints: checkpoints,
            jumpPads: jumpPads,
            enemySpawns: enemies
        )
    }

    private static func parseBlockType(_ token: String) -> BlockType {
        switch token {
        case "wood": return .wood
        case "metal": return .metal
        case "coins": return .coins
        default: return .mystery
        }
    }

    private static func tileKindForBlock(_ type: BlockType) -> TileKind {
        switch type {
        case .mystery: return .mysteryBlock
        case .wood: return .woodBlock
        case .metal: return .metalBlock
        case .coins: return .coinBlock
        }
    }

    private static func makeDefaultFallback(world: Int, level: Int) -> GameLevel {
        var grid = TileGrid(width: 32, height: 12)
        for c in 0..<32 {
            grid.setTile(.platform, col: c, row: 0)
        }
        return GameLevel(
            world: world,
            level: level,
            screens: 2,
            backgroundSet: "background\(min(max(world, 1), 7))",
            platformTile: "platform\(min(max(world, 1), 7))",
            playerSpawn: TileCoord(col: 1, row: 2),
            goal: TileCoord(col: 28, row: 2),
            grid: grid,
            platforms: [PlatformSpan(col: 0, row: 0, length: 32)],
            blocks: [BlockSpan(col: 5, row: 4, type: .mystery, length: 1)],
            coins: [],
            enemySpawns: [EnemySpawn(col: 8, row: 1, kind: .taserBot)]
        )
    }
}
