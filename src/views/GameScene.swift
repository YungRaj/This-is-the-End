//
//  GameScene.swift
//  This is the End
//

import SpriteKit
import UIKit

/// The primary SpriteKit gameplay scene hosting the SNES-style streamed level, 3-panel background
/// ring buffer, `UInt8` ``TileGrid``, Storm Six (``Player``), AI-driven enemies, mystery/wood/metal/coin
/// blocks, animated exit portal, HUD panels, and touch controls.
class GameScene: SKScene, SKPhysicsContactDelegate, BulletDelegate {
    /// The playable Storm Six character instance.
    var player: Player
    /// Active save slot ``GameData`` driving HUD values and world/level selection.
    var state: GameData?
    /// Parsed SNES-style level definition currently loaded in this scene.
    private(set) var levelData: GameLevel!
    /// Tile dimensions in scene points (`tileWidth = size.width / 6`, `tileHeight = size.height / 16`).
    private(set) var tileSize: CGSize = .zero
    /// Bottom-left origin of tile `(0, 0)` in ``level`` coordinates.
    private(set) var gridOrigin: CGPoint = .zero
    /// 3-node background ring buffer wrapping seamlessly as the camera scrolls (`O(1)` nodes).
    private var backgroundRing: [SKSpriteNode] = []
    /// Scrolling 16-bit midground parallax skyline/canyon/station silhouette layer (`zPosition = -7`).
    private var parallaxMidground: SKNode?
    /// Index of the next unspawned enemy in ``GameLevel/enemySpawns`` (`x`-sorted cursor).
    private var nextEnemySpawnIndex: Int = 0
    /// Currently active streamed ``Enemy`` nodes inside the camera window.
    private var activeEnemies: [Enemy] = []
    /// Active enemy-fired ``Bullet`` nodes tracked for off-screen cleanup.
    private var activeEnemyBullets: [Bullet] = []
    /// Previous frame timestamp for delta-time (`dt`) AI updates.
    private var lastUpdateTime: TimeInterval = 0
    /// Guards against firing multiple level-complete notifications.
    private var didCompleteLevel: Bool = false
    /// Active respawn point in ``level`` coordinates (starts at `playerSpawn`, updated by checkpoints).
    private var activeCheckpointPos: CGPoint = .zero
    /// Active world-specific environmental hazard controller (ice slide, sandstorms, magma, lasers, meteors).
    var worldHazardController: WorldHazardController?
    /// Moving hover platforms tracked each frame so Storm Six rides them smoothly.
    private var movingPlatformTrackers: [MovingPlatformTracker] = []
    /// Gameplay clock (seconds) driving every moving platform's deterministic motion curve.
    private var platformClock: TimeInterval = 0
    private var demoTarget: DemoTarget?
    private var demoJumpVy: CGFloat = 0
    private var demoFramesSinceJump: Int = 99
    private var demoPrevVy: CGFloat = 0
    private var demoTraceFrame: Int = 0
    private var demoMeasuredGravity: CGFloat = 0
    private var demoPrevAirborne = false
    private var demoFrameDt: TimeInterval = 0
    private var demoLastProgressX: CGFloat = -999
    private var demoStuckFrames: Int = 0
    /// Current rapid-kill combo multiplier (`1x`..`5x`).
    private var comboCount: Int = 0
    /// Remaining seconds before the kill combo resets.
    private var comboTimer: TimeInterval = 0
    /// Compact HUD label showing active buffs (`RIFLE`, `SHIELD`, `SPEED`, `JUMP`).
    private var powerUpStatusLabel: SKLabelNode?
    /// Top-center Boss V health bar container and fill node (shown when Boss V is active).
    private var bossBarContainer: SKNode?
    private var bossBarFill: SKSpriteNode?
    private var bossBarMaxWidth: CGFloat = 0
    /// Bottom-center stage progress mini-bar tracking Storm Six from Spawn to Goal Portal.
    private var progressDot: SKShapeNode?
    private var progressTrackWidth: CGFloat = 0
    private var levelStartX: CGFloat = 0
    private var levelGoalX: CGFloat = 1

    /// HUD panel displaying the zero-padded score.
    var scorePanel: GameInfoPanel?
    /// HUD panel displaying the current world number.
    var worldPanel: GameInfoPanel?
    /// HUD panel displaying remaining lives.
    var livesPanel: GameInfoPanel?
    /// HUD panel displaying collected coins.
    var coinsPanel: GameInfoPanel?
    /// HUD panel displaying player health.
    var healthPanel: GameInfoPanel?
    /// HUD panel displaying the current level number.
    var currentLevelPanel: GameInfoPanel?
    /// Root container node for scrolling backgrounds, platforms, blocks, enemies, portal, and ``player``.
    var level: SKSpriteNode
    /// Top-left pause button.
    var pauseButton: SKButton
    /// Bottom-right left-movement button.
    var leftButton: SKButton
    /// Bottom-right right-movement button.
    var rightButton: SKButton
    /// Bottom-left weapon fire button.
    var fireButton: SKButton
    /// Bottom-left jump button.
    var jumpButton: SKButton
    /// Cached platform and block nodes used by ``checkAllCollisions(_:)``.
    var rectangles: [SKNode] = []

    /// Initializes the gameplay scene, loads ``player``, and prepares the HUD/control buttons.
    init(size: CGSize, gameStateData state: GameData?) {
        self.state = state
        self.player = Player.loadPlayerInstance()
        self.player.state = state

        var levelSize = size
        levelSize.width *= 20
        self.level = SKSpriteNode()
        self.level.size = levelSize
        self.level.position = CGPoint(x: -size.width / 2, y: 0)

        let buttonSize = CGSize(width: size.width / 8, height: size.height / 6)
        let childSize = CGSize(width: buttonSize.width * 0.7, height: buttonSize.height * 0.7)
        let pauseButtonSize = CGSize(width: size.width / 12, height: size.height / 8)
        let pauseSymbolSize = CGSize(width: pauseButtonSize.width * 2 / 3, height: pauseButtonSize.height * 2 / 3)

        let squareButton = SKTexture(imageNamed: "squarebutton.png")
        let pauseTex = SKTexture(imageNamed: "pausesymbol.png")
        let arrowTex = SKTexture(imageNamed: "arrow.png")
        let fireTex = SKTexture(imageNamed: "stormSix_fire.png")
        let jumpTex = SKTexture(imageNamed: "stormSix_jump.png")

        self.pauseButton = SKButton.button(texture: squareButton, size: pauseButtonSize, childTexture: pauseTex, childSize: pauseSymbolSize)
        self.leftButton = SKButton.button(texture: squareButton, size: buttonSize, childTexture: arrowTex, childSize: childSize)
        self.rightButton = SKButton.button(texture: squareButton, size: buttonSize, childTexture: arrowTex, childSize: childSize)
        self.fireButton = SKButton.button(texture: squareButton, size: buttonSize, childTexture: fireTex, childSize: childSize)
        self.jumpButton = SKButton.button(texture: squareButton, size: buttonSize, childTexture: jumpTex, childSize: childSize)

        super.init(size: size)
        self.anchorPoint = CGPoint(x: 0.5, y: 0.5)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Configures the level, HUD, controls, and physics world once presented in an `SKView`.
    override func didMove(to view: SKView) {
        guard let delegate = UIApplication.shared.delegate as? AppDelegate,
              let rootVC = delegate.window?.rootViewController,
              rootVC.children.last is GameInstanceVC else {
            return
        }

        if UIDevice.current.userInterfaceIdiom == .pad {
            setUpPadScene()
        } else {
            setUpPhoneScene()
        }
    }

    /// Builds the iPad layout (delegates to ``setUpPhoneScene()`` with proportional sizing).
    private func setUpPadScene() {
        setUpPhoneScene()
    }

    /// Converts integer tile coordinate `(col, row)` into its center point in ``level`` coordinates.
    private func tileCenter(col: Int, row: Int) -> CGPoint {
        CGPoint(
            x: gridOrigin.x + (CGFloat(col) + 0.5) * tileSize.width,
            y: gridOrigin.y + (CGFloat(row) + 0.5) * tileSize.height
        )
    }

    /// Loads the active ``GameLevel``, constructs the 3-panel background ring buffer, terrain, blocks,
    /// coins, exit portal, HUD, controls, and Storm Six's physics body.
    private func setUpPhoneScene() {
        physicsWorld.contactDelegate = self

        let worldNum = Int(state?.worlds ?? 1)
        let levelNum = Int(state?.levels ?? 1)
        let loaded = GameLevel.load(world: worldNum, level: levelNum)
        levelData = loaded
        // Autopilot playtest runs are silent unless explicitly asked for sound (`--demo-sound`).
        let args = ProcessInfo.processInfo.arguments
        let silentDemo = args.contains("--record-demo") && !args.contains("--demo-sound")
        SoundEngine.shared.isMuted = !PlayerSettings.shared.soundEnabled || silentDemo

        tileSize = CGSize(width: size.width / 6, height: size.height / 16)
        gridOrigin = CGPoint(x: size.width / 12, y: -size.height / 8 - tileSize.height)
        level.size = CGSize(width: CGFloat(loaded.widthInTiles) * tileSize.width + size.width, height: size.height)

        // 1. SNES-style 3-panel background ring buffer (O(1) nodes regardless of level length).
        backgroundColor = UIColor(red: 0.05, green: 0.06, blue: 0.13, alpha: 1.0)
        // 3-panel sets use "<set>-1/2/3.png"; single-image sets (e.g. background6/7) repeat "<set>.png".
        let hasPanels = Bundle.main.path(forResource: "\(loaded.backgroundSet)-1", ofType: "png") != nil
        let bgTextures = (1...3).map { i -> SKTexture in
            SKTexture(imageNamed: hasPanels ? "\(loaded.backgroundSet)-\(i).png" : "\(loaded.backgroundSet).png")
        }
        backgroundRing = []
        let bgPanelSize = CGSize(width: size.width + 1.0, height: size.height * 1.15)
        for i in 0..<3 {
            let panel = SKSpriteNode(texture: bgTextures[i], color: .clear, size: bgPanelSize)
            panel.position = CGPoint(x: -size.width / 2 + CGFloat(i) * size.width, y: 0)
            panel.zPosition = -10
            level.addChild(panel)
            backgroundRing.append(panel)
        }

        addChild(level)

        // 1b. Multi-layer 16-bit parallax midground skyline/canyon/station silhouettes + scenic street props.
        let midground = LevelDecor.buildParallaxMidground(
            world: loaded.world,
            levelWidth: level.size.width,
            viewportSize: size
        )
        level.addChild(midground)
        parallaxMidground = midground
        LevelDecor.populateStreetProps(in: level, levelData: loaded, tileSize: tileSize, gridOrigin: gridOrigin)

        // 2. Terrain platforms from run-length P spans.
        // Render tiles visually + architectural foundations/girders and attach ONE merged static
        // SKPhysicsBody per contiguous span so Box2D has zero internal vertical seams ("ghost vertices").
        let platformTex = SKTexture(imageNamed: loaded.platformTile)
        let theme = WorldTheme.forWorld(loaded.world)
        let foundationColor = theme.foundation
        let girderColor = theme.girder

        for span in loaded.platforms {
            for offset in 0..<span.length {
                let platform = Platform(texture: platformTex)
                platform.size = tileSize
                platform.position = tileCenter(col: span.col + offset, row: span.row)
                platform.zPosition = 0
                level.addChild(platform)
            }

            let spanWidth = tileSize.width * CGFloat(span.length)
            let spanSize = CGSize(width: spanWidth, height: tileSize.height)
            let spanCenterX = gridOrigin.x + (CGFloat(span.col) + CGFloat(span.length) * 0.5) * tileSize.width
            let spanCenterY = gridOrigin.y + (CGFloat(span.row) + 0.5) * tileSize.height

            if span.row == 0 {
                // Solid subterranean foundation beneath ground streets so floors feel grounded.
                let foundationHeight = size.height * 0.42
                let foundation = SKSpriteNode(
                    color: foundationColor,
                    size: CGSize(width: spanWidth, height: foundationHeight)
                )
                foundation.position = CGPoint(
                    x: spanCenterX,
                    y: spanCenterY - tileSize.height * 0.5 - foundationHeight * 0.5
                )
                foundation.zPosition = -4
                level.addChild(foundation)
            } else if span.length >= 4 {
                // Architectural support girders under elevated rooftops and catwalks.
                let pillarHeight = CGFloat(span.row) * tileSize.height
                let pillarWidth = max(8, tileSize.width * 0.16)
                for endOffset in [tileSize.width * 0.35, spanWidth - tileSize.width * 0.35] {
                    let pillar = SKSpriteNode(
                        color: girderColor,
                        size: CGSize(width: pillarWidth, height: pillarHeight)
                    )
                    pillar.position = CGPoint(
                        x: gridOrigin.x + CGFloat(span.col) * tileSize.width + endOffset,
                        y: spanCenterY - tileSize.height * 0.5 - pillarHeight * 0.5
                    )
                    pillar.zPosition = -5
                    level.addChild(pillar)
                }
            }

            let collider = SKNode()
            collider.name = "platformSpan"
            collider.position = CGPoint(x: spanCenterX, y: spanCenterY)
            let body = SKPhysicsBody(rectangleOf: spanSize)
            body.categoryBitMask = PhysicsCategory.platform
            body.friction = 0.0
            body.restitution = 0.0
            body.isDynamic = false
            body.allowsRotation = false
            collider.physicsBody = body
            level.addChild(collider)
        }

        // 2b. Sloped ramps (inclines & declines) from S directives.
        for slope in loaded.slopes {
            let x0 = gridOrigin.x + CGFloat(slope.col) * tileSize.width
            let width = CGFloat(slope.length) * tileSize.width
            let y0 = gridOrigin.y + CGFloat(slope.startRow + 1) * tileSize.height
            let y1 = gridOrigin.y + CGFloat(slope.endRow + 1) * tileSize.height
            let baseRow = min(slope.startRow, slope.endRow)
            let baseY = gridOrigin.y + CGFloat(baseRow) * tileSize.height

            let slopePath = CGMutablePath()
            slopePath.move(to: CGPoint(x: 0, y: 0))
            slopePath.addLine(to: CGPoint(x: width, y: 0))
            slopePath.addLine(to: CGPoint(x: width, y: y1 - baseY))
            slopePath.addLine(to: CGPoint(x: 0, y: y0 - baseY))
            slopePath.closeSubpath()

            let slopeNode = SKShapeNode(path: slopePath)
            slopeNode.name = Platform.slopePlatformName
            slopeNode.position = CGPoint(x: x0, y: baseY)
            slopeNode.fillColor = foundationColor
            slopeNode.strokeColor = .clear
            slopeNode.lineWidth = 0.0
            slopeNode.zPosition = 0

            // Tile the world's actual platform texture along the sloped top surface so inclines
            // and declines blend seamlessly with flat platforms in every world.
            let slopeAngle = atan2(y1 - y0, width)
            let slopeLen = hypot(width, y1 - y0)
            let segCount = max(1, Int(ceil(slopeLen / tileSize.width)))
            let segW = slopeLen / CGFloat(segCount)
            for i in 0..<segCount {
                let frac = (CGFloat(i) + 0.5) / CGFloat(segCount)
                let sx = width * frac
                let sy = (y0 - baseY) + ((y1 - baseY) - (y0 - baseY)) * frac - tileSize.height * 0.48
                let cap = SKSpriteNode(texture: platformTex, size: CGSize(width: segW + 2, height: tileSize.height))
                cap.position = CGPoint(x: sx, y: sy)
                cap.zRotation = slopeAngle
                cap.zPosition = 2
                slopeNode.addChild(cap)
            }

            // Crisp structural struts along the ramp interior.
            let deckThick = tileSize.height * 0.42
            let strutCount = max(2, slope.length)
            for i in 1..<strutCount {
                let frac = CGFloat(i) / CGFloat(strutCount)
                let sx = width * frac
                let sy = (y0 - baseY) + ((y1 - baseY) - (y0 - baseY)) * frac
                let strutPath = CGMutablePath()
                strutPath.move(to: CGPoint(x: sx, y: 2))
                strutPath.addLine(to: CGPoint(x: sx, y: max(2, sy - deckThick)))
                let strut = SKShapeNode(path: strutPath)
                strut.strokeColor = girderColor.withAlphaComponent(0.75)
                strut.lineWidth = 2.0
                strut.zPosition = 0.5
                slopeNode.addChild(strut)
            }

            // Grounded subterranean fill beneath row-0 ramps so they blend into street foundations.
            if baseRow == 0 {
                let foundationHeight = size.height * 0.42
                let foundation = SKSpriteNode(
                    color: foundationColor,
                    size: CGSize(width: width, height: foundationHeight)
                )
                foundation.position = CGPoint(x: x0 + width * 0.5, y: baseY - foundationHeight * 0.5)
                foundation.zPosition = -4
                level.addChild(foundation)
            }

            let slopeRatio = (y1 - y0) / max(1, width)
            slopeNode.userData = [Platform.slopeRatioKey: slopeRatio]

            let body = SKPhysicsBody(polygonFrom: slopePath)
            body.categoryBitMask = PhysicsCategory.platform
            body.friction = 0.0
            body.restitution = 0.0
            body.isDynamic = false
            body.allowsRotation = false
            slopeNode.physicsBody = body
            level.addChild(slopeNode)
        }

        // 2c. Terraced staircase steps from ST directives.
        for stair in loaded.steps {
            for i in 0..<stair.stepCount {
                let stepCol = stair.col + i * stair.treadWidth
                let stepRow = stair.startRow + i * stair.stepDeltaRow
                let stepWidth = tileSize.width * CGFloat(stair.treadWidth)
                let stepCenterX = gridOrigin.x + (CGFloat(stepCol) + CGFloat(stair.treadWidth) * 0.5) * tileSize.width
                let stepCenterY = gridOrigin.y + (CGFloat(stepRow) + 0.5) * tileSize.height

                for offset in 0..<stair.treadWidth {
                    let tile = Platform(texture: platformTex)
                    tile.size = tileSize
                    tile.position = tileCenter(col: stepCol + offset, row: stepRow)
                    tile.zPosition = 0
                    level.addChild(tile)
                }

                // Architectural riser column extending from step underside down to ground baseline.
                let riserTop = stepCenterY - tileSize.height * 0.5
                let riserBottom = gridOrigin.y - (stepRow <= 0 ? size.height * 0.42 : 0)
                let riserHeight = max(tileSize.height * 0.5, riserTop - riserBottom)
                let riser = SKSpriteNode(
                    color: foundationColor,
                    size: CGSize(width: stepWidth, height: riserHeight)
                )
                riser.position = CGPoint(x: stepCenterX, y: riserTop - riserHeight * 0.5)
                riser.zPosition = -3
                level.addChild(riser)

                // Crisp vertical riser border trim so each step reads clearly.
                let trimW: CGFloat = 3.0
                for side in [-1.0, 1.0] as [CGFloat] {
                    let trim = SKSpriteNode(
                        color: girderColor,
                        size: CGSize(width: trimW, height: riserHeight)
                    )
                    trim.position = CGPoint(
                        x: stepCenterX + side * (stepWidth * 0.5 - trimW * 0.5),
                        y: riserTop - riserHeight * 0.5
                    )
                    trim.zPosition = -2.5
                    level.addChild(trim)
                }

                let collider = SKNode()
                collider.name = "stepPlatform"
                collider.position = CGPoint(x: stepCenterX, y: stepCenterY)
                let body = SKPhysicsBody(rectangleOf: CGSize(width: stepWidth, height: tileSize.height))
                body.categoryBitMask = PhysicsCategory.platform
                body.friction = 0.0
                body.restitution = 0.0
                body.isDynamic = false
                body.allowsRotation = false
                collider.physicsBody = body
                level.addChild(collider)
            }
        }

        // 2d. Crumbling / falling bridge platforms from F directives.
        let bridgeTex = SKTexture(imageNamed: "metalblock")
        bridgeTex.filteringMode = .nearest
        for span in loaded.fallingBridges {
            for offset in 0..<span.length {
                let seg = SKSpriteNode(texture: bridgeTex, color: .orange, size: CGSize(width: tileSize.width, height: tileSize.height * 0.85))
                seg.colorBlendFactor = 0.45
                seg.name = "fallingBridge"
                seg.position = tileCenter(col: span.col + offset, row: span.row)
                seg.zPosition = 1
                let body = SKPhysicsBody(rectangleOf: seg.size)
                body.categoryBitMask = PhysicsCategory.fallingBridge
                body.friction = 0.0
                body.restitution = 0.0
                body.isDynamic = false
                body.allowsRotation = false
                seg.physicsBody = body
                level.addChild(seg)
            }
        }

        // 3. Interactive blocks from B spans (bottom-anchored to span.row so floor crates sit flush
        // on top of platforms and overhead blocks leave exact predictable headroom).
        let blockSize = CGSize(width: size.height / 8, height: size.height / 8)
        for span in loaded.blocks {
            let tex = SKTexture(imageNamed: Block.textureName(for: span.type))
            tex.filteringMode = .nearest
            for offset in 0..<span.length {
                let block = Block(texture: tex)
                block.type = span.type
                block.tileCoord = TileCoord(col: span.col + offset, row: span.row)
                block.size = blockSize
                let baseCenter = tileCenter(col: span.col + offset, row: span.row)
                let bottomY = gridOrigin.y + CGFloat(span.row) * tileSize.height
                block.position = CGPoint(x: baseCenter.x, y: bottomY + blockSize.height * 0.5)

                let body = SKPhysicsBody(rectangleOf: blockSize)
                body.categoryBitMask = PhysicsCategory.block
                body.friction = 0.0
                body.restitution = 0.0
                body.mass = 3.0
                body.isDynamic = false
                body.allowsRotation = false
                block.physicsBody = body
                level.addChild(block)
            }
        }

        // 4. Collectible coin arcs from C spans.
        let coinSize = CGSize(width: size.height / 11, height: size.height / 11)
        for span in loaded.coins {
            for offset in 0..<span.length {
                let coin = Coin()
                coin.size = coinSize
                coin.position = tileCenter(col: span.col + offset, row: span.row)
                let body = SKPhysicsBody(circleOfRadius: coinSize.width * 0.45)
                body.isDynamic = false
                body.categoryBitMask = PhysicsCategory.item
                body.collisionBitMask = 0
                body.contactTestBitMask = PhysicsCategory.player
                coin.physicsBody = body
                level.addChild(coin)
            }
        }

        // 4b. Moving hover platforms from M directives.
        let movingTex = SKTexture(imageNamed: "moving_platform")
        movingTex.filteringMode = .nearest
        for mp in loaded.movingPlatforms {
            let mpWidth = tileSize.width * CGFloat(mp.length)
            let mpSize = CGSize(width: mpWidth, height: tileSize.height)
            let node = Platform(texture: movingTex)
            node.name = Platform.movingPlatformName
            node.size = mpSize
            let startX = gridOrigin.x + (CGFloat(mp.col) + CGFloat(mp.length) * 0.5) * tileSize.width
            let startY = gridOrigin.y + (CGFloat(mp.row) + 0.5) * tileSize.height
            node.position = CGPoint(x: startX, y: startY)

            let body = SKPhysicsBody(rectangleOf: mpSize)
            body.categoryBitMask = PhysicsCategory.platform
            body.friction = 0.0
            body.restitution = 0.0
            body.isDynamic = false
            body.allowsRotation = false
            node.physicsBody = body

            level.addChild(node)
            movingPlatformTrackers.append(MovingPlatformTracker(
                node: node,
                origin: node.position,
                travel: CGVector(dx: mp.dxTiles * tileSize.width, dy: mp.dyTiles * tileSize.height),
                period: mp.period,
                lastPos: node.position,
                lastDelta: .zero
            ))
        }

        // 4c. Floor laser-spike hazards from H directives.
        let spikeTex = SKTexture(imageNamed: "hazard_spike")
        spikeTex.filteringMode = .nearest
        let spikeSize = CGSize(width: tileSize.width * 0.85, height: tileSize.height * 1.1)
        for span in loaded.hazards {
            for offset in 0..<span.length {
                let spike = SKSpriteNode(texture: spikeTex, color: .clear, size: spikeSize)
                spike.name = "hazard"
                let base = tileCenter(col: span.col + offset, row: span.row)
                let floorTopY = gridOrigin.y + CGFloat(span.row) * tileSize.height
                spike.position = CGPoint(x: base.x, y: floorTopY + spikeSize.height * 0.45)

                let body = SKPhysicsBody(rectangleOf: CGSize(width: spikeSize.width * 0.75, height: spikeSize.height * 0.7))
                body.isDynamic = false
                body.categoryBitMask = PhysicsCategory.hazard
                body.collisionBitMask = 0
                body.contactTestBitMask = PhysicsCategory.player
                spike.physicsBody = body
                level.addChild(spike)
            }
        }

        // 4d. Mid-level checkpoints from CHECKPOINT directives.
        let cpOffTex = SKTexture(imageNamed: "checkpoint_off")
        cpOffTex.filteringMode = .nearest
        let cpSize = CGSize(width: size.height / 7, height: size.height / 5.5)
        for cp in loaded.checkpoints {
            let beacon = SKSpriteNode(texture: cpOffTex, color: .clear, size: cpSize)
            beacon.name = "checkpoint"
            let base = tileCenter(col: cp.col, row: cp.row)
            let floorTopY = gridOrigin.y + CGFloat(cp.row) * tileSize.height
            beacon.position = CGPoint(x: base.x, y: floorTopY + cpSize.height * 0.5)

            let body = SKPhysicsBody(rectangleOf: cpSize)
            body.isDynamic = false
            body.categoryBitMask = PhysicsCategory.checkpoint
            body.collisionBitMask = 0
            body.contactTestBitMask = PhysicsCategory.player
            beacon.physicsBody = body
            level.addChild(beacon)
        }

        // 4e. High-launch jump pads from J directives.
        let jpTex = SKTexture(imageNamed: "jump_pad")
        jpTex.filteringMode = .nearest
        let jpSize = CGSize(width: tileSize.width * 0.7, height: tileSize.height * 1.1)
        for jp in loaded.jumpPads {
            let pad = SKSpriteNode(texture: jpTex, color: .clear, size: jpSize)
            pad.name = "jumpPad"
            let base = tileCenter(col: jp.col, row: jp.row)
            let floorTopY = gridOrigin.y + CGFloat(jp.row) * tileSize.height
            pad.position = CGPoint(x: base.x, y: floorTopY + jpSize.height * 0.45)

            let body = SKPhysicsBody(rectangleOf: jpSize)
            body.isDynamic = false
            body.categoryBitMask = PhysicsCategory.jumpPad
            body.collisionBitMask = 0
            body.contactTestBitMask = PhysicsCategory.player
            pad.physicsBody = body
            level.addChild(pad)
        }

        // 5. Animated exit goal portal.
        let portalTextures = (1...4).map { idx -> SKTexture in
            let tex = SKTexture(imageNamed: "portal_\(idx)")
            tex.filteringMode = .nearest
            return tex
        }
        let portalSize = CGSize(width: size.height / 5, height: size.height / 3.2)
        let portal = SKSpriteNode(texture: portalTextures.first, color: .clear, size: portalSize)
        portal.name = "goalPortal"
        let goalBase = tileCenter(col: loaded.goal.col, row: loaded.goal.row)
        let goalFloorY = gridOrigin.y + CGFloat(max(1, loaded.goal.row - 1)) * tileSize.height
        portal.position = CGPoint(x: goalBase.x, y: goalFloorY + portalSize.height * 0.5)
        portal.run(SKAction.repeatForever(SKAction.animate(with: portalTextures, timePerFrame: 0.14)))
        let portalBody = SKPhysicsBody(rectangleOf: portalSize)
        portalBody.isDynamic = false
        portalBody.categoryBitMask = PhysicsCategory.goal
        portalBody.collisionBitMask = 0
        portalBody.contactTestBitMask = PhysicsCategory.player
        portal.physicsBody = portalBody
        level.addChild(portal)

        rectangles = level.children.filter {
            let cat = $0.physicsBody?.categoryBitMask
            return cat == PhysicsCategory.platform || cat == PhysicsCategory.block
        }

        // 6. HUD panels.
        worldPanel = GameInfoPanel(
            type: .world,
            position: CGPoint(x: size.width / 4 - size.width / 2, y: size.height / 2 - size.height / 24),
            size: CGSize(width: size.width / 6, height: size.height / 24),
            state: state
        )
        currentLevelPanel = GameInfoPanel(
            type: .level,
            position: CGPoint(x: size.width / 4 - size.width / 2, y: size.height / 2 - size.height / 8),
            size: CGSize(width: size.width / 6, height: size.height / 24),
            state: state
        )
        livesPanel = GameInfoPanel(
            type: .lives,
            position: CGPoint(x: size.width * 0.45 - size.width / 2, y: size.height / 2 - size.height / 24),
            size: CGSize(width: size.width / 5.5, height: size.height / 24),
            state: state
        )
        healthPanel = GameInfoPanel(
            type: .health,
            position: CGPoint(x: size.width * 0.45 - size.width / 2, y: size.height / 2 - size.height / 8),
            size: CGSize(width: size.width / 5, height: size.height / 24),
            state: state
        )
        scorePanel = GameInfoPanel(
            type: .score,
            position: CGPoint(x: size.width / 2 - size.width / 3.85, y: size.height / 2 - size.height / 24),
            size: CGSize(width: size.width / 2.5, height: size.height / 24),
            state: state
        )
        coinsPanel = GameInfoPanel(
            type: .coins,
            position: CGPoint(x: size.width / 2 - size.width / 5, y: size.height / 2 - size.height / 8),
            size: CGSize(width: size.width / 4, height: size.height / 24),
            state: state
        )

        // World 7 (the Moon) has low gravity: higher, floatier jumps for everyone.
        let gravityScale: CGFloat = (levelData?.world ?? 1) >= 7 ? 0.72 : 1.0
        physicsWorld.gravity = CGVector(dx: 0, dy: -size.height / 187.5 * gravityScale)

        // 7. Spawn Storm Six cleanly on top of his starting platform, sized to his texture's true
        // aspect ratio so he is never squashed or stretched horizontally.
        let sceneSize = frame.size
        let playerHeight = sceneSize.height / 3.6
        let playerTexSize = player.texture?.size() ?? CGSize(width: 1, height: 1)
        let playerAspect = playerTexSize.height > 0 ? playerTexSize.width / playerTexSize.height : 1.0
        player.size = CGSize(width: playerHeight * playerAspect, height: playerHeight)
        let spawnCenter = tileCenter(col: loaded.playerSpawn.col, row: loaded.playerSpawn.row)
        let playerFloorY = gridOrigin.y + tileSize.height
        let initialSpawn = CGPoint(x: spawnCenter.x, y: playerFloorY + player.size.height * 0.52)
        player.position = initialSpawn
        activeCheckpointPos = initialSpawn
        level.addChild(player)

        // 8. Controls.
        leftButton.contents?.zRotation = .pi / 2
        rightButton.contents?.zRotation = 3 * .pi / 2

        pauseButton.position = CGPoint(x: sceneSize.width / 12 - sceneSize.width / 2, y: sceneSize.height / 1.1 - sceneSize.height / 2)
        leftButton.position = CGPoint(x: sceneSize.width / 1.5 - sceneSize.width / 2, y: sceneSize.height / 12 - sceneSize.height / 2)
        rightButton.position = CGPoint(x: (sceneSize.width / 1.5) + leftButton.size.width * 1.5 - size.width / 2, y: sceneSize.height / 12 - sceneSize.height / 2)
        fireButton.position = CGPoint(x: sceneSize.width / 8 - sceneSize.width / 2, y: sceneSize.height / 12 - sceneSize.height / 2)
        jumpButton.position = CGPoint(x: sceneSize.width / 3.5 - sceneSize.width / 2, y: sceneSize.height / 12 - sceneSize.height / 2)

        leftButton.alpha = 0.6
        rightButton.alpha = 0.6
        fireButton.alpha = 0.6
        jumpButton.alpha = 0.6

        addChild(pauseButton)
        addChild(leftButton)
        addChild(rightButton)
        addChild(fireButton)
        addChild(jumpButton)
        if let worldPanel { addChild(worldPanel) }
        if let currentLevelPanel { addChild(currentLevelPanel) }
        if let livesPanel { addChild(livesPanel) }
        if let healthPanel { addChild(healthPanel) }
        if let scorePanel { addChild(scorePanel) }
        if let coinsPanel { addChild(coinsPanel) }

        // Keep hitbox anchored to the original battle-tested dimensions (flush with Storm Six's boots)
        // so headroom under balconies and ferry/gap physics stay identical regardless of visual sprite size.
        let bodyHeight = (sceneSize.height / 4.6) * 0.88
        let bodyCenterY = -(player.size.height - bodyHeight) * 0.5
        let playerBody = makeChamferedPhysicsBody(
            size: CGSize(width: (sceneSize.width / 5.0) * 0.32, height: bodyHeight),
            center: CGPoint(x: 0, y: bodyCenterY)
        )
        let solidMask = PhysicsCategory.platform | PhysicsCategory.level | PhysicsCategory.block | PhysicsCategory.enemy | PhysicsCategory.fallingBridge
        playerBody.categoryBitMask = PhysicsCategory.player
        playerBody.collisionBitMask = solidMask
        playerBody.contactTestBitMask = solidMask | PhysicsCategory.item | PhysicsCategory.enemyBullet | PhysicsCategory.goal | PhysicsCategory.hazard | PhysicsCategory.checkpoint | PhysicsCategory.jumpPad
        playerBody.friction = 0.0
        playerBody.restitution = 0.0
        playerBody.allowsRotation = false
        playerBody.mass = 1.0
        player.physicsBody = playerBody

        // Active power-up status pill bar beneath the HUD.
        let statusLabel = SKLabelNode(fontNamed: "Courier-Bold")
        statusLabel.fontSize = max(11, size.height * 0.036)
        statusLabel.fontColor = .cyan
        statusLabel.horizontalAlignmentMode = .center
        statusLabel.position = CGPoint(x: 0, y: size.height / 2 - size.height * 0.19)
        statusLabel.zPosition = 25
        addChild(statusLabel)
        powerUpStatusLabel = statusLabel

        let mods = BadgeModifiers.from()
        let difficulty = PlayerSettings.shared.difficulty
        if let state {
            if !difficulty.carriesOverHealth || state.health <= 0 {
                state.health = mods.maxHealth
            } else if state.health >= 100 && mods.maxHealth > state.health {
                state.health = mods.maxHealth
            }
            state.captureLevelStartSnapshot()
        }
        player.usedLastStandThisStage = false
        worldHazardController = WorldHazardController(world: loaded.world)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUseStoredPowerUp(_:)),
            name: .useStoredPowerUp,
            object: nil
        )

        // Bottom-center Stage Progress Mini-Bar (Spawn -> Checkpoint -> Exit Portal).
        levelStartX = initialSpawn.x
        levelGoalX = max(initialSpawn.x + 1, goalBase.x)
        let trackW = size.width * 0.24
        progressTrackWidth = trackW
        let progressContainer = SKNode()
        progressContainer.position = CGPoint(x: 0, y: -size.height / 2 + size.height * 0.055)
        progressContainer.zPosition = 25

        let track = SKSpriteNode(color: UIColor(white: 0.15, alpha: 0.75), size: CGSize(width: trackW, height: 5))
        progressContainer.addChild(track)

        for cp in loaded.checkpoints {
            let cpX = tileCenter(col: cp.col, row: cp.row).x
            let cpRatio = max(0, min(1, (cpX - levelStartX) / (levelGoalX - levelStartX)))
            let tick = SKSpriteNode(color: .green, size: CGSize(width: 3, height: 10))
            tick.position = CGPoint(x: -trackW * 0.5 + cpRatio * trackW, y: 0)
            progressContainer.addChild(tick)
        }

        let portalMarker = SKSpriteNode(color: .yellow, size: CGSize(width: 5, height: 10))
        portalMarker.position = CGPoint(x: trackW * 0.5, y: 0)
        progressContainer.addChild(portalMarker)

        let dot = SKShapeNode(circleOfRadius: 4.5)
        dot.fillColor = .cyan
        dot.strokeColor = .white
        dot.lineWidth = 1.0
        dot.position = CGPoint(x: -trackW * 0.5, y: 0)
        progressContainer.addChild(dot)
        progressDot = dot
        addChild(progressContainer)

        // Initial camera-window enemy spawn pass + arcade stage title card + 16-bit BGM.
        nextEnemySpawnIndex = 0
        activeEnemies = []
        streamEnemiesInWindow()
        showStageTitleCard(world: loaded.world, level: loaded.level, title: loaded.title)
        SoundEngine.shared.startMusic(forWorld: loaded.world)
    }

    /// Displays a sleek retro arcade stage intro banner that slides in and fades out cleanly.
    private func showStageTitleCard(world: Int, level: Int, title: String) {
        let banner = SKNode()
        banner.position = CGPoint(x: 0, y: size.height * 0.14)
        banner.zPosition = 40
        banner.alpha = 0

        let bg = SKShapeNode(rectOf: CGSize(width: size.width * 0.56, height: size.height * 0.20), cornerRadius: 8)
        bg.fillColor = UIColor(red: 0.04, green: 0.05, blue: 0.12, alpha: 0.82)
        bg.strokeColor = .cyan
        bg.lineWidth = 2.0
        banner.addChild(bg)

        let sub = SKLabelNode(fontNamed: "Courier-Bold")
        sub.text = "WORLD \(world)-\(level)"
        sub.fontSize = max(12, size.height * 0.042)
        sub.fontColor = .cyan
        sub.position = CGPoint(x: 0, y: size.height * 0.025)
        banner.addChild(sub)

        let main = SKLabelNode(fontNamed: "Courier-Bold")
        main.text = title
        main.fontSize = max(16, size.height * 0.062)
        main.fontColor = .white
        main.position = CGPoint(x: 0, y: -size.height * 0.05)
        banner.addChild(main)

        addChild(banner)
        banner.run(SKAction.sequence([
            SKAction.fadeIn(withDuration: 0.25),
            SKAction.wait(forDuration: 1.7),
            SKAction.group([
                SKAction.moveBy(x: 0, y: 24, duration: 0.35),
                SKAction.fadeOut(withDuration: 0.35),
            ]),
            SKAction.removeFromParent(),
        ]))
    }

    /// Updates the compact power-up status pill bar (`RIFLE • SHIELD • SPEED • JUMP`).
    private func updatePowerUpHUD() {
        var tags: [String] = []
        if player.hasRifle { tags.append("RIFLE") }
        if player.shieldHits > 0 { tags.append("SHIELD x\(player.shieldHits)") }
        if player.speedBoostTimer > 0 { tags.append("SPEED \(Int(ceil(player.speedBoostTimer)))s") }
        if player.jumpBoostTimer > 0 { tags.append("JUMP \(Int(ceil(player.jumpBoostTimer)))s") }
        if comboCount > 1 { tags.append("\(comboCount)x COMBO") }
        powerUpStatusLabel?.text = tags.joined(separator: "  •  ")
    }

    // MARK: - Demo Autopilot (`--record-demo`)

    /// A landing spot the autopilot is aiming for: a moving platform (by tracker index) or a static ledge.
    private enum DemoTarget: Equatable {
        case moving(Int)
        case ground(top: CGFloat, left: CGFloat, right: CGFloat)
    }

    /// Predicted touchdown for a jump: seconds until landing and the x the autopilot should steer to.
    private struct DemoLanding {
        let time: CGFloat
        let aimX: CGFloat
    }

    /// Gravity in points/s², measured from real free-fall frames (falls back to SpriteKit's 150 pt/m scale).
    private var demoGravity: CGFloat { demoMeasuredGravity > 0 ? demoMeasuredGravity : abs(physicsWorld.gravity.dy) * 150 }

    /// Storm Six's horizontal run speed in points/s (mirrors ``Player/action()``).
    private var demoRunSpeed: CGFloat {
        (size.width / 5.0) * (18 * kFrameRate / 667) * (player.speedBoostTimer > 0 ? 1.28 : 1.0)
    }

    private var demoFeetY: CGFloat { player.position.y - player.size.height * 0.5 }
    private var demoBodyHalfW: CGFloat { (size.width / 5.0) * 0.16 }

    /// Left/right/top of a target `tau` seconds from now (exact for moving platforms thanks to the
    /// deterministic cosine motion curve).
    private func demoRect(_ target: DemoTarget, after tau: CGFloat) -> (left: CGFloat, right: CGFloat, top: CGFloat) {
        switch target {
        case let .moving(i):
            let tr = movingPlatformTrackers[i]
            let p = tr.position(at: platformClock + TimeInterval(tau))
            let hw = tr.node.size.width * 0.5
            return (p.x - hw, p.x + hw, p.y + tr.node.size.height * 0.5)
        case let .ground(top, left, right):
            return (left, right, top)
        }
    }

    /// Simulates a ballistic arc from (`x0`, `feet0`) with vertical speed `vy0` and full air control,
    /// and returns where/when Storm Six can safely touch down on `target` (or `nil` if he can't).
    private func demoSolveLanding(x0: CGFloat, feet0: CGFloat, vy0: CGFloat, target: DemoTarget) -> DemoLanding? {
        let g = demoGravity
        let reach = demoRunSpeed * 0.9
        let margin = demoBodyHalfW + tileSize.width * 0.15
        let step: CGFloat = 1.0 / 60.0
        var t = step
        var cleared = false
        while t <= 6.0 {
            let feet = feet0 + vy0 * t - 0.5 * g * t * t
            let vy = vy0 - g * t
            let r = demoRect(target, after: t)
            if feet > r.top + 1 { cleared = true }
            if cleared && vy < 0 && feet <= r.top + 1 {
                let lo = max(r.left + margin, x0 - reach * t)
                let hi = min(r.right - margin, x0 + reach * t)
                guard hi - lo >= tileSize.width * 0.1 else { return nil }
                let center = (r.left + r.right) * 0.5
                return DemoLanding(time: t, aimX: min(max(center, lo), hi))
            }
            t += step
        }
        return nil
    }

    /// The moving platform Storm Six is currently standing on, if any.
    private func demoSupportingPlatform() -> Int? {
        guard player.isStanding else { return nil }
        let feet = demoFeetY
        return movingPlatformTrackers.indices.first { i in
            let n = movingPlatformTrackers[i].node
            let top = n.position.y + n.size.height * 0.5
            return abs(player.position.x - n.position.x) <= n.size.width * 0.5 + demoBodyHalfW && abs(feet - top) < tileSize.height * 0.6
        }
    }

    /// Static ledges whose left edge lies in columns `(fromCol, fromCol + 6]`, one per row,
    /// splitting around floor hazards so the autopilot never aims to land directly on a spike.
    private func demoGroundZones(afterCol fromCol: Int, grid: TileGrid) -> [DemoTarget] {
        let hazards = levelData?.hazards ?? []
        func hasHazard(col: Int, row: Int) -> Bool {
            hazards.contains { $0.col == col && $0.row == row }
        }
        var zones: [DemoTarget] = []
        for r in 0..<grid.height {
            for c in (fromCol + 1)...(fromCol + 6) where grid.isSolid(col: c, row: r) && !grid.isSolid(col: c, row: r + 1) && !hasHazard(col: c, row: r + 1) {
                var e = c
                while e < c + 40 && grid.isSolid(col: e + 1, row: r) && !grid.isSolid(col: e + 1, row: r + 1) && !hasHazard(col: e + 1, row: r + 1) { e += 1 }
                zones.append(.ground(
                    top: gridOrigin.y + CGFloat(r + 1) * tileSize.height,
                    left: gridOrigin.x + CGFloat(c) * tileSize.width,
                    right: gridOrigin.x + CGFloat(e + 1) * tileSize.width
                ))
                break
            }
        }
        return zones
    }

    /// Presses left/right to move Storm Six toward `x` (dead zone of ~1 frame of travel).
    private func demoSteer(toward x: CGFloat) {
        let dz = max(2, demoRunSpeed / 60)
        rightButton.isSelected = x > player.position.x + dz
        leftButton.isSelected = x < player.position.x - dz
    }

    /// Attract-mode autopilot. General moving-platform logic: while grounded next to a gap it
    /// simulates its own jump arc against every reachable ledge/platform (using the platforms'
    /// exact future positions) and only jumps when a safe touchdown exists; in the air it keeps
    /// steering toward where the target will be at touchdown.
    private func driveDemoPlay() {
        guard let levelData else { return }
        let grid = levelData.grid
        let ox = gridOrigin.x, oy = gridOrigin.y, tw = tileSize.width, th = tileSize.height
        let vy = player.physicsBody?.velocity.dy ?? 0

        // Learn the real jump launch speed at the exact liftoff frame of a jump we triggered
        // (grounded last frame, rising now), adding back one frame of gravity.
        // Measure gravity from consecutive airborne frames (exponential moving average).
        if !player.isStanding && demoPrevAirborne && demoFrameDt > 0 && player.jumpPadGraceTimer <= 0 {
            let g = (demoPrevVy - vy) / CGFloat(demoFrameDt)
            if g > 50 && g < 5000 {
                demoMeasuredGravity = demoMeasuredGravity > 0 ? demoMeasuredGravity * 0.9 + g * 0.1 : g
            }
        }
        demoPrevAirborne = !player.isStanding
        demoFramesSinceJump += 1
        if demoFramesSinceJump <= 12 && demoPrevVy <= 30 && vy > 60 && vy < th * 40 {
            demoJumpVy = vy + demoGravity / 60
        }
        demoPrevVy = vy
        let launchVy = demoJumpVy > 0 ? demoJumpVy : th * 8

        func pressJump() {
            jumpButton.isSelected = true
            demoFramesSinceJump = 0
        }

        let rawCol = (player.position.x - ox) / tw
        let col = Int(floor(rawCol))
        let colFrac = rawCol - CGFloat(col)
        let feetRow = max(0, Int(floor((demoFeetY + 1 - oy) / th)))
        let floorRow = max(0, feetRow - 1)
        jumpButton.isSelected = false
        defer {
            demoTraceFrame += 1
            if demoTraceFrame % 10 == 0 && ProcessInfo.processInfo.arguments.contains("--demo-trace") {
                let tgt: String
                switch demoTarget { case let .moving(i)?: tgt = "M\(i)"; case .ground?: tgt = "G"; case nil: tgt = "-" }
                let line = String(format: " col=%.2f feet=%.2f st=%d vy=%.0f vx=%.0f jv=%.0f g=%.0f L=%d R=%d J=%d F=%d T=%@ stuck=%d\n", rawCol, (demoFeetY - oy) / th, player.isStanding ? 1 : 0, vy, player.physicsBody?.velocity.dx ?? 0, demoJumpVy, demoGravity, leftButton.isSelected ? 1 : 0, rightButton.isSelected ? 1 : 0, jumpButton.isSelected ? 1 : 0, fireButton.isSelected ? 1 : 0, tgt, demoStuckFrames)
                let path = "/tmp/tite_trace_\(state?.worlds ?? 0)-\(state?.levels ?? 0).txt"
                if let h = FileHandle(forWritingAtPath: path) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile() } else { try? line.write(toFile: path, atomically: false, encoding: .utf8) }
            }
        }

        // ---- Moving-platform planner --------------------------------------------------------
        let support = demoSupportingPlatform()
        if player.isStanding && demoFramesSinceJump >= 12 { demoTarget = nil }
        // A jump pad (or stomp bounce) launched us harder than our own jump: the old plan is void.
        if demoTarget != nil && !player.isStanding && demoFramesSinceJump > 6 && vy > launchVy * 1.15 { demoTarget = nil }

        // Knocked into the air without a plan over or descending toward an open pit (enemy hit,
        // crumbling floor, bounce): pick a safe landing spot (never hijacking a jump-pad launch,
        // which should fly forward onto the elevated rampart instead of steering back onto the pad).
        let overPit = !(0...max(0, floorRow)).contains { grid.isSolid(col: col, row: $0) }
        let descendingIntoPit = vy < 0 && !(0...max(0, floorRow)).contains { grid.isSolid(col: col + 1, row: $0) }
        if demoTarget == nil && !player.isStanding && player.jumpPadGraceTimer <= 0 && demoFramesSinceJump > 6 && vy < launchVy * 1.15 && (overPit || descendingIntoPit) {
            var options: [DemoTarget] = demoGroundZones(afterCol: col - 1, grid: grid)
            options += movingPlatformTrackers.indices.map { DemoTarget.moving($0) }
            var bestLanding: (DemoTarget, DemoLanding)?
            for option in options {
                guard let landing = demoSolveLanding(x0: player.position.x, feet0: demoFeetY, vy0: vy, target: option) else { continue }
                if bestLanding == nil || landing.aimX > bestLanding!.1.aimX { bestLanding = (option, landing) }
            }
            if let bestLanding { demoTarget = bestLanding.0 }
        }

        if let target = demoTarget, !player.isStanding {
            // Airborne: re-solve from the live state and steer toward the predicted touchdown.
            // Keep firing if a live enemy is right in front of the landing zone on a static ledge.
            if case .ground = target {
                fireButton.isSelected = activeEnemies.contains { e in
                    e.state != .dead && e.position.x > player.position.x && e.position.x - player.position.x < tw * 4.5 && abs(e.position.y - player.position.y) < th * 4.0
                }
            } else {
                fireButton.isSelected = false
            }
            if let landing = demoSolveLanding(x0: player.position.x, feet0: demoFeetY, vy0: vy, target: target) {
                demoSteer(toward: landing.aimX)
            } else {
                let r = demoRect(target, after: 0.1)
                demoSteer(toward: (r.left + r.right) * 0.5)
            }
            return
        }

        let frontCol = Int(floor((player.position.x + demoBodyHalfW + tw * 0.3 - ox) / tw))
        let gapAhead = support != nil || !grid.isSolid(col: frontCol, row: floorRow) || !grid.isSolid(col: col + 1, row: floorRow)

        let padUnderfoot = levelData.jumpPads.contains { $0.row == feetRow && $0.col >= col - 1 && $0.col <= col + 1 }
        if player.isStanding && gapAhead && !padUnderfoot {
            fireButton.isSelected = false

            // Candidate targets ahead: other moving platforms + static ledges past this support.
            var candidates: [DemoTarget] = []
            let supportRight: CGFloat
            if let s = support {
                let n = movingPlatformTrackers[s].node
                supportRight = n.position.x + n.size.width * 0.5
            } else {
                var edge = max(frontCol, col + 1)
                while edge > col && !grid.isSolid(col: edge - 1, row: floorRow) { edge -= 1 }
                supportRight = ox + CGFloat(edge) * tw
            }
            let afterCol = Int(floor((supportRight - ox) / tw)) - 1
            candidates += demoGroundZones(afterCol: max(afterCol, col), grid: grid)
            for i in movingPlatformTrackers.indices where i != support {
                let tr = movingPlatformTrackers[i]
                let reachRight = max(tr.origin.x, tr.origin.x + tr.travel.dx) + tr.node.size.width * 0.5
                if reachRight > supportRight + tw * 0.25 { candidates.append(.moving(i)) }
            }

            // Pick the best currently-feasible jump: static ground first, then the nearest platform.
            var best: (DemoTarget, DemoLanding)?
            for c in candidates {
                // Jumping off a rising lift adds the lift's upward speed to the launch.
                let liftVy = support != nil ? max(0, vy) : 0
                guard let landing = demoSolveLanding(x0: player.position.x, feet0: demoFeetY, vy0: launchVy + liftVy, target: c),
                      landing.aimX > player.position.x - tw * 0.25 else { continue }
                if let b = best {
                    if case .ground = b.0 { continue }
                    if case .ground = c { best = (c, landing); continue }
                    if landing.aimX < b.1.aimX { best = (c, landing) }
                } else {
                    best = (c, landing)
                }
            }

            if let (target, landing) = best {
                demoTarget = target
                demoSteer(toward: landing.aimX)
                pressJump()
                return
            }

            // No safe jump yet: hold a good launch spot and wait for the platform to come around.
            if let s = support {
                let n = movingPlatformTrackers[s].node
                demoSteer(toward: n.position.x + (n.size.width * 0.5 - demoBodyHalfW - tw * 0.2) * 0.5)
            } else {
                demoSteer(toward: supportRight - demoBodyHalfW - tw * 0.12)
            }
            demoLastProgressX = player.position.x
            demoStuckFrames = 0
            return
        }

        // ---- Generic run-and-gun logic ----------------------------------------------------------
        let enemyAhead = activeEnemies.contains { e in
            e.state != .dead && e.position.x > player.position.x && e.position.x - player.position.x < tw * 5.5 && abs(e.position.y - player.position.y) < th * 4.5
        }
        let crateAhead = levelData.blocks.contains { b in
            b.type == .wood && b.col > col && b.col <= col + 3 && abs(b.row - feetRow) <= 1
        }
        fireButton.isSelected = enemyAhead || crateAhead

        // Spiked ground enemies (e.g. iceCrawler, magmaCrawler, duneScorpion, sporeStalker) hurt if stomped:
        // hold ground briefly to gun them down when we have clear line-of-sight, then advance & vault if still alive.
        let spikedEnemyAhead: Enemy? = activeEnemies.first { (e: Enemy) -> Bool in
            guard e.state != .dead, e.spec.isSpiked else { return false }
            guard e.spec.behavior != .flyer else { return false }
            let dx = e.position.x - player.position.x
            let dy = abs(e.position.y - player.position.y)
            guard dx > 0 && dx < tw * 3.2 && dy < th * 2.2 else { return false }
            let enemyCol = Int(floor((e.position.x - gridOrigin.x) / tw))
            return grid.hasHorizontalLineOfSight(fromCol: col, toCol: enemyCol, row: feetRow)
        }
        if let spiked = spikedEnemyAhead, player.isStanding {
            let dx = spiked.position.x - player.position.x
            fireButton.isSelected = true
            demoStuckFrames += 1
            if dx > tw * 1.15 && demoStuckFrames < 72 {
                // Hold position facing right for up to ~1.2s to gun down the spiked enemy.
                leftButton.isSelected = false
                rightButton.isSelected = false
                return
            } else if dx <= tw * 1.45 {
                // Close enough to vault cleanly over its spiked back at full speed.
                leftButton.isSelected = false
                rightButton.isSelected = true
                pressJump()
                demoStuckFrames = 0
                return
            }
        }

        let jumpPadAhead = levelData.jumpPads.contains { j in j.row == feetRow && j.col >= col && j.col <= col + 1 }
        let spikeAhead = levelData.hazards.contains { h in h.row == feetRow && h.col >= col && h.col <= col + 1 }
        let staticGap = !jumpPadAhead && !grid.isSolid(col: col + 1, row: floorRow)

        // Survival-priority world-hazard avoidance: ONLY dodge when standing on safe static ground
        // (never hesitate on crumbling bridges, moving ferries, or pit edges where falling is fatal).
        let isOnSafeStaticGround = player.isStanding
            && !staticGap
            && grid.isSolid(col: col, row: floorRow)
            && !WorldHazardController.isUnstableColumn(col, in: levelData)
        if let avoidance = worldHazardController?.recommendedAvoidance(
            playerPos: player.position,
            isOnSafeStaticGround: isOnSafeStaticGround,
            tileWidth: tw,
            playerHeight: player.size.height
        ), avoidance != .none {
            demoLastProgressX = player.position.x
            demoStuckFrames = 0
            switch avoidance {
            case .wait:
                leftButton.isSelected = false
                rightButton.isSelected = false
                return
            case .jump:
                leftButton.isSelected = false
                rightButton.isSelected = true
                pressJump()
                return
            case .none:
                break
            }
        }

        let closeEnemyAhead = activeEnemies.contains { e in
            e.state != .dead && !e.spec.isSpiked && e.position.x > player.position.x && e.position.x - player.position.x < tw * 1.45 && abs(e.position.y - player.position.y) < th * 3.5
        }
        let solidBlockAhead = levelData.blocks.contains { b in
            (b.type == .metal || b.type == .wood) && b.row >= floorRow && b.row <= feetRow + 2 && b.col >= col && b.col <= col + 2
        }
        let mysteryAbove = levelData.blocks.contains { b in
            (b.type == .mystery || b.type == .coins) && b.col == col && b.row == floorRow + 6
        }
        let lowerFloorBelowGap = floorRow >= 5 && grid.isSolid(col: col + 1, row: 0)

        if abs(player.position.x - demoLastProgressX) < 1.5 {
            demoStuckFrames += 1
        } else {
            demoLastProgressX = player.position.x
            demoStuckFrames = 0
        }
        let forceUnstickJump = demoStuckFrames > 24
        if forceUnstickJump {
            fireButton.isSelected = false
            if demoStuckFrames > 32 { demoStuckFrames = 0 }
        }

        leftButton.isSelected = false
        rightButton.isSelected = true
        if player.isStanding && (spikeAhead || closeEnemyAhead || solidBlockAhead || (staticGap && !lowerFloorBelowGap && colFrac >= 0.30) || mysteryAbove || forceUnstickJump) {
            pressJump()
        }
    }

    /// Updates the bottom-center stage progress indicator dot as Storm Six advances toward the portal.
    private func updateStageProgressHUD() {
        guard let progressDot, progressTrackWidth > 0 else { return }
        let ratio = max(0, min(1, (player.position.x - levelStartX) / (levelGoalX - levelStartX)))
        progressDot.position.x = -progressTrackWidth * 0.5 + ratio * progressTrackWidth
    }

    /// Updates or hides the top-center Boss V health bar whenever Villain V is active on screen.
    private func updateBossHUD() {
        guard let boss = activeEnemies.first(where: { $0.spec.kind == .bossV && $0.state != .dead }) else {
            bossBarContainer?.removeFromParent()
            bossBarContainer = nil
            bossBarFill = nil
            return
        }

        if bossBarContainer == nil {
            let container = SKNode()
            container.position = CGPoint(x: 0, y: size.height / 2 - size.height * 0.25)
            container.zPosition = 30

            let barW = size.width * 0.42
            let barH = max(10, size.height * 0.032)
            bossBarMaxWidth = barW

            let title = SKLabelNode(fontNamed: "Courier-Bold")
            title.text = "VILLAIN V"
            title.fontSize = max(11, size.height * 0.036)
            title.fontColor = .red
            title.position = CGPoint(x: 0, y: barH * 0.8)
            container.addChild(title)

            let bg = SKSpriteNode(color: UIColor(white: 0.1, alpha: 0.88), size: CGSize(width: barW + 4, height: barH + 4))
            container.addChild(bg)

            let fill = SKSpriteNode(color: .red, size: CGSize(width: barW, height: barH))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: -barW * 0.5, y: 0)
            container.addChild(fill)

            addChild(container)
            bossBarContainer = container
            bossBarFill = fill
        }

        let ratio = max(0, min(1, CGFloat(boss.health) / CGFloat(max(1, boss.maxHP))))
        bossBarFill?.size.width = bossBarMaxWidth * ratio
        bossBarFill?.color = ratio > 0.5 ? .orange : .red
    }

    /// Triggers a crumbling bridge segment to shake, drop away, and reform 3.5 seconds later.
    private func triggerFallingBridge(_ seg: SKSpriteNode) {
        guard seg.name == "fallingBridge" else { return }
        seg.name = "fallingBridgeTriggered"
        let origin = seg.position
        let origSize = seg.size
        SoundEngine.shared.play(.crumble)
        ParticleFX.spawnDustPuff(in: level, at: CGPoint(x: origin.x, y: origin.y - origSize.height * 0.4), color: .orange)

        let shake = SKAction.repeat(SKAction.sequence([
            SKAction.moveBy(x: -3, y: 0, duration: 0.045),
            SKAction.moveBy(x: 6, y: 0, duration: 0.045),
            SKAction.moveBy(x: -3, y: 0, duration: 0.045),
        ]), count: 3)

        let drop = SKAction.run { [weak seg] in
            guard let seg else { return }
            disablePhysicsSafely(on: seg)
        }
        let fallAway = SKAction.group([
            SKAction.moveBy(x: 0, y: -size.height * 0.45, duration: 0.45),
            SKAction.fadeOut(withDuration: 0.45),
        ])
        let respawn = SKAction.run { [weak seg] in
            guard let seg else { return }
            seg.position = origin
            seg.alpha = 0
            seg.name = "fallingBridge"
            let body = SKPhysicsBody(rectangleOf: origSize)
            body.categoryBitMask = PhysicsCategory.fallingBridge
            body.friction = 0.0
            body.restitution = 0.0
            body.isDynamic = false
            body.allowsRotation = false
            seg.physicsBody = body
            seg.run(SKAction.fadeIn(withDuration: 0.25))
        }

        seg.run(SKAction.sequence([shake, drop, fallAway, SKAction.wait(forDuration: 3.2), respawn]))
    }

    /// Wraps the 3-panel background ring buffer horizontally and pins it vertically to the camera
    /// so high rooftop climbs and jump-pad launches never expose an empty gray sky.
    private func updateBackgroundRing() {
        guard backgroundRing.count == 3 else { return }
        let cameraX = player.position.x
        let w = size.width
        let cameraCenterY = -level.position.y
        for panel in backgroundRing {
            if panel.position.x + w * 1.5 < cameraX {
                panel.position.x += w * 3
            } else if panel.position.x - w * 1.5 > cameraX {
                panel.position.x -= w * 3
            }
            panel.position.y = cameraCenterY
        }
    }

    /// SNES-style `x`-sorted streaming cursor: spawns enemies as they enter `cameraX + 1.5 * screenWidth`
    /// and prunes dead or far-behind enemy nodes.
    private func streamEnemiesInWindow() {
        guard let levelData else { return }
        let spawnHorizonX = player.position.x + size.width * 1.5
        let spawns = levelData.enemySpawns

        while nextEnemySpawnIndex < spawns.count {
            let entry = spawns[nextEnemySpawnIndex]
            let spawnPos = tileCenter(col: entry.col, row: entry.row)
            if spawnPos.x > spawnHorizonX {
                break
            }

            // Size from the art's true aspect ratio (never squash/stretch sprites).
            let spec = EnemySpec.spec(for: entry.kind)
            let standTex = SKTexture(imageNamed: spec.standTexture)
            let texSize = standTex.size()
            let aspect = texSize.height > 0 ? texSize.width / texSize.height : 1
            let enemyHeight = size.height * spec.heightScreenFraction
            let enemySize = CGSize(width: enemyHeight * aspect, height: enemyHeight)

            let enemy = Enemy(kind: entry.kind, size: enemySize)
            if entry.kind == .bossV {
                enemy.configureBoss(world: levelData.world)
            }
            let floorTopY = gridOrigin.y + CGFloat(entry.row) * tileSize.height
            enemy.position = CGPoint(x: spawnPos.x, y: floorTopY + enemySize.height * 0.45)
            level.addChild(enemy)
            activeEnemies.append(enemy)
            nextEnemySpawnIndex += 1
        }

        // Remove dead enemies from active tracking.
        activeEnemies.removeAll { $0.parent == nil || $0.state == .dead }
    }

    /// Clears a shattered block tile from ``GameLevel/grid`` so AI and line-of-sight immediately see open space.
    func clearTile(col: Int, row: Int) {
        levelData?.grid.setTile(.empty, col: col, row: row)
    }

    /// Registers and adds an enemy projectile to the scene so it is cleaned up if it leaves viewport bounds.
    /// Spawns a boss-summoned minion standing on the ground near `x` (capped at 4 live minions).
    func spawnMinion(kind: EnemyKind, nearX x: CGFloat) {
        guard let levelData else { return }
        let liveMinions = activeEnemies.filter { $0.isMinion && $0.state != .dead }.count
        guard liveMinions < 4 else { return }
        let col = Int(floor((x - gridOrigin.x) / tileSize.width))
        // Find the floor under that column.
        var floorRow = -1
        for r in stride(from: levelData.grid.height - 1, through: 0, by: -1) where levelData.grid.isSolid(col: col, row: r) {
            floorRow = r
            break
        }
        guard floorRow >= 0 else { return }
        let spec = EnemySpec.spec(for: kind)
        let tex = SKTexture(imageNamed: spec.standTexture)
        let aspect = tex.size().height > 0 ? tex.size().width / tex.size().height : 1
        let h = size.height * spec.heightScreenFraction
        let minion = Enemy(kind: kind, size: CGSize(width: h * aspect, height: h))
        minion.isMinion = true
        let floorTopY = gridOrigin.y + CGFloat(floorRow + 1) * tileSize.height
        minion.position = CGPoint(x: gridOrigin.x + (CGFloat(col) + 0.5) * tileSize.width, y: floorTopY + h * 0.45)
        minion.alpha = 0
        minion.run(SKAction.fadeIn(withDuration: 0.25))
        level.addChild(minion)
        activeEnemies.append(minion)
        ParticleFX.spawnExplosionSparks(in: level, at: minion.position, isBoss: false)
    }

    func registerEnemyBullet(_ bullet: Bullet) {
        activeEnemyBullets.append(bullet)
        addChild(bullet)
    }

    /// Removes `bullet` from ``activeEnemyBullets`` (`BulletDelegate`).
    func removeBullet(_ bullet: Bullet) {
        activeEnemyBullets.removeAll { $0 === bullet }
    }

    /// Removes any enemy-fired projectiles that have flown outside the visible scene frame.
    private func trashEnemyBullets() {
        let offscreen = activeEnemyBullets.filter { !frame.contains($0.position) }
        for bullet in offscreen {
            bullet.removeFromParent()
            removeBullet(bullet)
        }
    }

    override func willMove(from view: SKView) {
        cleanUpGameScene()
    }

    /// Re-centers the scrolling ``level`` horizontally on Storm Six after each update cycle.
    override func didFinishUpdate() {
        if let node = level.childNode(withName: "stormSix") {
            center(on: node)
        }
    }

    /// Re-centers the scrolling ``level`` horizontally on Storm Six after physics simulation.
    override func didSimulatePhysics() {
        if let node = level.childNode(withName: "stormSix") {
            center(on: node)
        }
    }

    /// Translates `node.parent` horizontally to keep `node` centered, and smoothly pans vertically
    /// whenever Storm Six climbs onto high rooftop routes or launches off a jump pad.
    private func center(on node: SKNode) {
        guard let parentNode = node.parent, let scene = node.scene else { return }
        let cameraPos = scene.convert(node.position, from: parentNode)
        let targetX = parentNode.position.x - cameraPos.x

        // Keep ground floor anchored at y = 0, but smoothly pan up when Storm Six rises into
        // the upper half of the viewport (e.g. jump pad launch or rooftop routes).
        let desiredYOffset = min(0, max(-size.height * 1.1, -(node.position.y - size.height * 0.05)))
        let smoothedY = parentNode.position.y + (desiredYOffset - parentNode.position.y) * 0.14
        parentNode.position = CGPoint(x: targetX, y: smoothedY)
        for panel in backgroundRing {
            panel.position.y = -smoothedY
        }
        if let parallaxMidground {
            // Scroll midground silhouettes at ~0.55x horizontal camera speed for rich SNES depth.
            parallaxMidground.position = CGPoint(x: player.position.x * 0.45, y: -smoothedY * 0.72)
        }
    }

    /// Carries Storm Six along with any moving hover platform or vertical elevator he is standing on.
    private func updateMovingPlatformRiding() {
        let playerHalfH = player.size.height * 0.5
        let playerFeetY = player.position.y - playerHalfH
        let playerVy = player.physicsBody?.velocity.dy ?? 0

        for i in 0..<movingPlatformTrackers.count {
            let mp = movingPlatformTrackers[i].node
            let prev = movingPlatformTrackers[i].lastPos
            let curr = mp.position
            movingPlatformTrackers[i].lastPos = curr

            let dx = curr.x - prev.x
            let dy = curr.y - prev.y
            movingPlatformTrackers[i].lastDelta = CGPoint(x: dx, y: dy)
            guard dx != 0 || dy != 0 else { continue }

            let halfW = mp.size.width * 0.5
            let mpTop = curr.y + mp.size.height * 0.5
            let onHoriz = abs(player.position.x - curr.x) <= halfW
            let onTop = abs(playerFeetY - mpTop) <= 14 && playerVy <= 50

            if onHoriz && onTop {
                player.position.x += dx
                if dy < 0 {
                    player.position.y += dy
                }
            }
        }
    }

    /// Spawns bouncing coin loot (or a Health pickup when injured) when an enemy is defeated.
    private func spawnLootDrop(at pos: CGPoint, isBoss: Bool) {
        let count = isBoss ? 5 : 2
        let coinSize = CGSize(width: size.height / 11, height: size.height / 11)
        for i in 0..<count {
            let drop: SKSpriteNode & CollectableItem
            if !isBoss && i == 0 && (state?.health ?? 100) <= 60 {
                drop = PowerUp(type: .health)
            } else {
                drop = Coin()
            }
            drop.size = coinSize
            drop.position = CGPoint(x: pos.x, y: pos.y + coinSize.height * 0.5)
            let body = SKPhysicsBody(circleOfRadius: coinSize.width * 0.45)
            body.isDynamic = true
            body.categoryBitMask = PhysicsCategory.item
            body.collisionBitMask = PhysicsCategory.platform | PhysicsCategory.block
            body.contactTestBitMask = PhysicsCategory.player
            body.allowsRotation = false
            body.restitution = 0.45
            let spread = CGFloat(i - count / 2) * 55 + CGFloat.random(in: -25...25)
            body.velocity = CGVector(dx: spread, dy: size.height * 0.55)
            drop.physicsBody = body
            level.addChild(drop)
        }
    }

    /// Awards score with rapid-kill combo multiplier (`1x`–`5x`), spawns loot drops, and pops an arcade banner.
    private func recordEnemyKill(_ enemy: Enemy, stomped: Bool) {
        Task { @MainActor in _ = GameCenterManager.shared.record(kills: 1) }
        spawnLootDrop(at: enemy.position, isBoss: enemy.spec.kind == .bossV)
        comboCount = min(5, comboCount + 1)
        comboTimer = 3.5
        let points = enemy.spec.scoreValue * Int32(comboCount)
        if let state {
            state.kills += 1
            state.score += points
        }
        if enemy.spec.kind == .bossV {
            showFloatingText("BOSS DEFEATED! +\(points)", at: enemy.position, color: .yellow)
            shakeCamera(intensity: 12)
        } else if comboCount > 1 {
            let prefix = stomped ? "STOMP! " : ""
            showFloatingText("\(prefix)\(comboCount)x COMBO! +\(points)", at: enemy.position, color: .cyan)
            shakeCamera(intensity: 5)
        } else {
            let prefix = stomped ? "STOMP! " : ""
            showFloatingText("\(prefix)+\(points)", at: enemy.position, color: .yellow)
            shakeCamera(intensity: 4)
        }
    }

    /// Per-frame game loop: updates delta-time, streams enemies, wraps the 3-panel background ring,
    /// steps ``Player/action()``, carries Storm Six on moving platforms, and updates active ``Enemy`` AI.
    override func update(_ currentTime: TimeInterval) {
        let appState = UIApplication.shared.applicationState
        if appState == .background || appState == .inactive {
            pauseGame()
        }

        let dt: TimeInterval
        if lastUpdateTime == 0 {
            dt = 1.0 / Double(kFrameRate)
        } else {
            dt = min(currentTime - lastUpdateTime, 0.05)
        }
        lastUpdateTime = currentTime

        if comboTimer > 0 {
            comboTimer = max(0, comboTimer - dt)
            if comboTimer == 0 {
                comboCount = 0
            }
        }

        if player.action(forKey: Player.actionDeathKey) != nil || didCompleteLevel {
            return
        }

        platformClock += dt
        for i in movingPlatformTrackers.indices {
            movingPlatformTrackers[i].node.position = movingPlatformTrackers[i].position(at: platformClock)
        }
        updateMovingPlatformRiding()
        if ProcessInfo.processInfo.arguments.contains("--record-demo") {
            demoFrameDt = dt
            driveDemoPlay()
        }
        player.action()
        worldHazardController?.update(dt: dt, in: self, player: player)
        updateBackgroundRing()
        streamEnemiesInWindow()
        trashEnemyBullets()
        updatePowerUpHUD()
        updateBossHUD()
        updateStageProgressHUD()

        // Crossing the goal portal's vertical finish line (even mid-jump over the portal) completes the stage.
        if !didCompleteLevel && player.position.x >= levelGoalX && player.position.y >= gridOrigin.y {
            completeLevel()
            return
        }

        if let grid = levelData?.grid {
            for enemy in activeEnemies {
                enemy.updateAI(dt: dt, player: player, grid: grid, tileSize: tileSize, gridOrigin: gridOrigin)
            }
        }
    }

    /// Resolves physics contacts between the player, enemies, player/enemy bullets, blocks, items, and the goal portal.
    func didBegin(_ contact: SKPhysicsContact) {
        let catA = contact.bodyA.categoryBitMask
        let catB = contact.bodyB.categoryBitMask

        func node(for mask: UInt32) -> SKNode? {
            if catA == mask { return contact.bodyA.node }
            if catB == mask { return contact.bodyB.node }
            return nil
        }

        let playerNode = node(for: PhysicsCategory.player)
        let platformNode = node(for: PhysicsCategory.platform)
        let levelNode = node(for: PhysicsCategory.level)
        let enemyNode = node(for: PhysicsCategory.enemy)
        let blockNode = node(for: PhysicsCategory.block)
        let bulletNode = node(for: PhysicsCategory.bullet)
        let enemyBulletNode = node(for: PhysicsCategory.enemyBullet)
        let itemNode = node(for: PhysicsCategory.item)
        let goalNode = node(for: PhysicsCategory.goal)
        let hazardNode = node(for: PhysicsCategory.hazard)
        let checkpointNode = node(for: PhysicsCategory.checkpoint)
        let jumpPadNode = node(for: PhysicsCategory.jumpPad)
        let fallingBridgeNode = node(for: PhysicsCategory.fallingBridge)

        if playerNode != nil && goalNode != nil {
            completeLevel()
            return
        } else if playerNode != nil, let bridge = fallingBridgeNode as? SKSpriteNode {
            if player.position.y >= bridge.position.y {
                triggerFallingBridge(bridge)
            }
            return
        } else if playerNode != nil, let pad = jumpPadNode as? SKSpriteNode {
            let currentDx = player.physicsBody?.velocity.dx ?? 0
            player.physicsBody?.velocity = CGVector(dx: currentDx, dy: size.height * 1.48)
            player.jumpPadGraceTimer = 0.45
            player.isStanding = false
            pad.run(SKAction.sequence([
                SKAction.scaleY(to: 1.45, duration: 0.08),
                SKAction.scaleY(to: 1.0, duration: 0.12),
            ]))
            SoundEngine.shared.play(.jumpPad)
            PlayerSettings.shared.triggerHaptic(.medium)
            ParticleFX.spawnJumpPadRings(in: level, at: pad.position)
            showFloatingText("BOOST!", at: pad.position, color: .green)
            return
        } else if playerNode != nil, let cp = checkpointNode as? SKSpriteNode, cp.name == "checkpoint" {
            cp.name = "checkpointActivated"
            disablePhysicsSafely(on: cp)
            let onTex = SKTexture(imageNamed: "checkpoint_on")
            onTex.filteringMode = .nearest
            cp.texture = onTex
            activeCheckpointPos = CGPoint(x: cp.position.x, y: cp.position.y + player.size.height * 0.25)
            SoundEngine.shared.play(.checkpoint)
            ParticleFX.spawnCheckpointBeam(in: level, at: cp.position)
            showFloatingText("CHECKPOINT!", at: cp.position, color: .green)
            return
        } else if playerNode != nil, let hazard = hazardNode {
            let baseDmg: Int32 = (hazard.name == "worldHazard") ? 20 : 25
            let scaledDmg = PlayerSettings.shared.difficulty.scaledHazardDamage(baseDmg)
            player.takeDamage(scaledDmg, fromX: hazard.position.x)
            shakeCamera(intensity: 6)
            return
        } else if let enemyBullet = enemyBulletNode as? Bullet {
            if playerNode != nil {
                player.takeDamage(enemyBullet.damage, fromX: enemyBullet.position.x)
                shakeCamera(intensity: 5)
            }
            enemyBullet.explode()
            return
        } else if playerNode != nil && platformNode != nil {
            return
        } else if playerNode != nil && levelNode != nil {
            return
        } else if let playerNode, let enemy = enemyNode as? Enemy {
            if playerNode.frame.origin.y >= enemy.position.y {
                if enemy.spec.isSpiked {
                    // Icicle/spike-backed enemies can't be stomped: ouch!
                    player.takeDamage(enemy.attackPower, fromX: enemy.position.x)
                    shakeCamera(intensity: 6)
                } else if enemy.spec.kind == .bossV || enemy.maxHP >= 4 {
                    // Bosses and armored enemies only take damage from a stomp.
                    SoundEngine.shared.play(.stomp)
                    let baseStomp: Int32 = (enemy.spec.kind == .bossV ? 2 : 1)
                    let stompDmg = baseStomp * BadgeModifiers.from().stompDamageMultiplier
                    if enemy.takeDamage(stompDmg, fromX: player.position.x) {
                        recordEnemyKill(enemy, stomped: true)
                    }
                } else {
                    enemy.death()
                    SoundEngine.shared.play(.stomp)
                    PlayerSettings.shared.triggerHaptic(.light)
                    recordEnemyKill(enemy, stomped: true)
                }
                // Classic arcade stomp bounce!
                player.physicsBody?.velocity = CGVector(dx: player.physicsBody?.velocity.dx ?? 0, dy: 0)
                player.physicsBody?.applyImpulse(CGVector(dx: 0, dy: size.height * 0.48))
                player.isStanding = false
                if player.currentState == .standing {
                    player.currentState = .idle
                }
            } else {
                player.takeDamage(enemy.attackPower, fromX: enemy.position.x)
                shakeCamera(intensity: 6)
            }
        } else if let bullet = bulletNode as? Bullet {
            if let enemy = enemyNode as? Enemy {
                let bulletInLevel = convert(bullet.position, to: level)
                let killed = enemy.takeDamage(bullet.damage, fromX: bulletInLevel.x)
                if killed {
                    recordEnemyKill(enemy, stomped: false)
                }
                disablePhysicsSafely(on: bullet)
                bullet.removeFromParent()
            } else if let block = blockNode as? Block, block.type == .wood {
                block.shatter()
                if let state { state.score += 25 }
                showFloatingText("+25", at: block.position, color: .orange)
                disablePhysicsSafely(on: bullet)
                bullet.removeFromParent()
            } else {
                bullet.explode()
            }
            bullet.delegate?.removeBullet(bullet)
        } else if let playerNode, let blockNode {
            let bottomOfBlock = blockNode.position.y - blockNode.frame.size.height * 0.5
            let blockHalfW = blockNode.frame.size.width * 0.5
            let horizontalOverlap = abs(playerNode.position.x - blockNode.position.x) <= blockHalfW + demoBodyHalfW * 0.85

            if horizontalOverlap && playerNode.position.y < bottomOfBlock {
                if let block = blockNode as? Block {
                    block.activateBlock()
                }
                player.isStanding = false
                player.currentState = .idle
                player.removeAction(forKey: Player.actionJumpKey)
            }
        } else if playerNode != nil, let item = itemNode as? CollectableItem {
            item.activate()
        }
    }

    /// Updates player standing state when leaving level boundary contact.
    func didEnd(_ contact: SKPhysicsContact) {
        let catA = contact.bodyA.categoryBitMask
        let catB = contact.bodyB.categoryBitMask

        let hasPlayer = (catA == PhysicsCategory.player) || (catB == PhysicsCategory.player)
        let hasLevel = (catA == PhysicsCategory.level) || (catB == PhysicsCategory.level)

        if hasPlayer && hasLevel {
            player.isStanding = false
            if player.currentState == .standing {
                player.currentState = .idle
            }
        }
    }

    /// Triggers ``pauseGame()`` when the user releases a touch inside ``pauseButton``.
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let point = touch.location(in: self)
            if pauseButton.frame.contains(point) {
                DispatchQueue.main.asyncAfter(deadline: .now() + TimeInterval(1.0 / kFrameRate)) { [weak self] in
                    self?.pauseGame()
                }
            }
        }
    }

    /// Displays a crisp floating score/status popup inside ``level`` that rises and fades out.
    func showFloatingText(_ text: String, at pos: CGPoint, color: SKColor) {
        let label = SKLabelNode(fontNamed: "Courier-Bold")
        label.text = text
        label.fontSize = max(14, size.height * 0.055)
        label.fontColor = color
        label.position = CGPoint(x: pos.x, y: pos.y + size.height * 0.08)
        label.zPosition = 20
        level.addChild(label)

        let rise = SKAction.moveBy(x: 0, y: size.height * 0.12, duration: 0.65)
        let fade = SKAction.fadeOut(withDuration: 0.65)
        label.run(SKAction.sequence([SKAction.group([rise, fade]), SKAction.removeFromParent()]))
    }

    /// Applies a subtle vertical screen-shake to ``level`` for impactful combat feedback.
    func shakeCamera(intensity: CGFloat) {
        let up = SKAction.moveBy(x: 0, y: intensity, duration: 0.04)
        let down = SKAction.moveBy(x: 0, y: -intensity * 2, duration: 0.05)
        let settle = SKAction.moveBy(x: 0, y: intensity, duration: 0.04)
        level.run(SKAction.sequence([up, down, settle]), withKey: "cameraShake")
    }

    /// Releases all on-screen control buttons so Storm Six never gets stuck running/firing across transitions.
    private func resetControls() {
        leftButton.isSelected = false
        rightButton.isSelected = false
        fireButton.isSelected = false
        jumpButton.isSelected = false
    }

    /// Called when ``Player/death()`` finishes: respawns at the last checkpoint if lives remain, else triggers ``gameOver()``.
    func handlePlayerDeathCompleted() {
        if ProcessInfo.processInfo.arguments.contains("--record-demo") {
            let line = String(format: "DEATH col=%.1f row=%.1f lives=%d\n", (player.position.x - gridOrigin.x) / tileSize.width, (player.position.y - gridOrigin.y) / tileSize.height, state?.lives ?? -1)
            if let h = FileHandle(forWritingAtPath: "/tmp/tite_demo_events_\(state?.worlds ?? 0)-\(state?.levels ?? 0).txt") { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile() } else { try? line.write(toFile: "/tmp/tite_demo_events_\(state?.worlds ?? 0)-\(state?.levels ?? 0).txt", atomically: false, encoding: .utf8) }
        }
        if ProcessInfo.processInfo.arguments.contains("--record-demo") {
            let line = String(format: "DEATH col=%.1f row=%.1f lives=%d\n", (player.position.x - gridOrigin.x) / tileSize.width, (player.position.y - gridOrigin.y) / tileSize.height, state?.lives ?? -1)
            if let h = FileHandle(forWritingAtPath: "/tmp/tite_demo_events.txt") { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile() } else { try? line.write(toFile: "/tmp/tite_demo_events.txt", atomically: false, encoding: .utf8) }
        }
        resetControls()
        if let state, state.lives > 0 {
            state.health = 100
            player.resetForRespawn(at: activeCheckpointPos)
            showFloatingText("LIVES: \(state.lives)", at: activeCheckpointPos, color: .cyan)
        } else {
            gameOver()
        }
    }

    /// Marks the level complete, pauses the scene, and broadcasts `.gameLevelCompleted` or `.gameWorldCompleted`.
    func completeLevel() {
        guard !didCompleteLevel else { return }
        didCompleteLevel = true
        resetControls()
        SoundEngine.shared.stopMusic()
        SoundEngine.shared.play(.levelComplete)
        view?.isPaused = true

        let currentLevel = state?.levels ?? 1
        if let score = state?.score {
            Task { @MainActor in GameCenterManager.shared.submitScore(Int(score)) }
        }
        let isFinalLevelOfWorld = currentLevel >= 3
        NotificationCenter.default.post(
            name: isFinalLevelOfWorld ? .gameWorldCompleted : .gameLevelCompleted,
            object: nil
        )
        if ProcessInfo.processInfo.arguments.contains("--record-demo") {
            try? "done".write(toFile: "/tmp/tite_demo_done_\(state?.worlds ?? 0)-\(state?.levels ?? 0)", atomically: true, encoding: .utf8)
        }
    }

    /// Pauses the scene and broadcasts ``Foundation/Notification/Name/gameOver``.
    func gameOver() {
        resetControls()
        SoundEngine.shared.stopMusic()
        if let score = state?.score {
            Task { @MainActor in GameCenterManager.shared.submitScore(Int(score)) }
        }
        view?.isPaused = true
        NotificationCenter.default.post(name: .gameOver, object: nil)
    }

    /// Pauses the scene and broadcasts ``Foundation/Notification/Name/gamePause``.
    func pauseGame() {
        resetControls()
        SoundEngine.shared.setMusicPaused(true)
        view?.isPaused = true
        NotificationCenter.default.post(name: .gamePause, object: nil)
    }

    /// Stops all actions and removes child nodes before teardown.
    private func cleanUpGameScene() {
        SoundEngine.shared.stopMusic()
        for child in children {
            child.removeAllActions()
        }
        activeEnemies.removeAll()
        activeEnemyBullets.removeAll()
        movingPlatformTrackers.removeAll()
        backgroundRing.removeAll()
        parallaxMidground = nil
        removeAllChildren()
        removeFromParent()
    }

    @objc private func handleUseStoredPowerUp(_ notification: Notification) {
        guard let raw = notification.object as? Int, let type = PowerUpType(rawValue: raw) else { return }
        let mods = BadgeModifiers.from()
        let boostDuration = 15.0 * mods.powerUpDurationMultiplier
        switch type {
        case .attack:
            player.hasRifle = true
            showFloatingText("LOADOUT: RIFLE!", at: player.position, color: .cyan)
        case .health:
            if let state {
                state.health = min(mods.maxHealth, state.health + 35)
            }
            showFloatingText("LOADOUT: +35 HP!", at: player.position, color: .green)
        case .defense:
            player.activateShield(hits: 2)
            showFloatingText("LOADOUT: SHIELD!", at: player.position, color: .cyan)
        case .jump:
            player.jumpBoostTimer = boostDuration
            showFloatingText("LOADOUT: HYPER JUMP!", at: player.position, color: .orange)
        case .run:
            player.speedBoostTimer = boostDuration
            showFloatingText("LOADOUT: TURBO SPEED!", at: player.position, color: .yellow)
        }
        SoundEngine.shared.play(.powerUp)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        cleanUpGameScene()
    }
}

/// Runtime state of an `M` moving platform. Motion is a deterministic cosine curve (SNES-style
/// sine-table movement), so any platform's position at any future time is known exactly.
private struct MovingPlatformTracker {
    let node: SKSpriteNode
    /// Center position at phase 0.
    let origin: CGPoint
    /// Full displacement between the two turning points.
    let travel: CGVector
    /// Seconds for a full there-and-back cycle.
    let period: TimeInterval
    var lastPos: CGPoint
    var lastDelta: CGPoint

    /// Center position at gameplay time `t` (eases in/out at both turning points).
    func position(at t: TimeInterval) -> CGPoint {
        let s = CGFloat((1 - cos(2 * Double.pi * t / period)) * 0.5)
        return CGPoint(x: origin.x + travel.dx * s, y: origin.y + travel.dy * s)
    }
}
