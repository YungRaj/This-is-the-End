//
//  GameScene.swift
//  This is the End
//

import SpriteKit
import UIKit

/// The primary SpriteKit gameplay scene hosting the scrolling level, physics world,
/// Storm Six (``Player``), enemies, mystery blocks, HUD panels, and touch controls.
class GameScene: SKScene, SKPhysicsContactDelegate {
    /// The playable Storm Six character instance.
    var player: Player
    /// Active save slot ``GameData`` driving HUD values and world selection.
    var state: GameData?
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
    /// Root container node for scrolling backgrounds, platforms, blocks, enemies, and ``player``.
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
    /// - Parameters:
    ///   - size: Viewport dimensions of the presenting `SKView`.
    ///   - state: Selected ``GameData`` save slot.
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

    /// Builds the iPad layout (currently delegates to ``setUpPhoneScene()`` with proportional sizing).
    private func setUpPadScene() {
        setUpPhoneScene()
    }

    /// Populates the scrolling backgrounds, platforms, mystery blocks, enemies, HUD panels, controls, and player physics.
    private func setUpPhoneScene() {
        physicsWorld.contactDelegate = self

        let worldNum = state?.worlds ?? 1
        var x: CGFloat = -size.width / 2

        let first = SKTexture(imageNamed: "background\(worldNum)-1.png")
        let second = SKTexture(imageNamed: "background\(worldNum)-2.png")
        let third = SKTexture(imageNamed: "background\(worldNum)-3.png")

        for i in 0...21 {
            let background = SKSpriteNode(texture: nil, color: .clear, size: size)
            switch i % 3 {
            case 0: background.texture = first
            case 1: background.texture = second
            default: background.texture = third
            }
            background.position = CGPoint(x: x, y: position.y)
            x += size.width
            level.addChild(background)
        }

        addChild(level)

        var numPlatforms = 0
        let platformSize = CGSize(width: size.width / 6, height: size.height / 16)
        x = size.width / 12

        while x <= level.size.width {
            var enemy: Enemy?
            switch numPlatforms % 8 {
            case 3:
                let bot = Enemy(name: "taserBot", size: CGSize(width: size.width / 5, height: size.height / 5), type: .alien)
                bot.canMove = true
                bot.canAttack = true
                enemy = bot
            case 7:
                let bot = Enemy(name: "missileBot", size: CGSize(width: size.width / 6, height: size.height / 5), type: .alien)
                bot.canMove = true
                bot.canAttack = true
                enemy = bot
            default:
                break
            }

            numPlatforms += 1

            if numPlatforms % 4 == 3 {
                let mysteryBlock = Block(texture: SKTexture(imageNamed: "mysteryblock"))
                mysteryBlock.type = .mystery
                mysteryBlock.size = CGSize(width: size.height / 8, height: size.height / 8)
                mysteryBlock.position = CGPoint(x: x, y: size.height / 4 + player.size.height * 2)

                let body = SKPhysicsBody(rectangleOf: mysteryBlock.size)
                body.categoryBitMask = PhysicsCategory.block
                body.mass = 3.0
                body.isDynamic = false
                body.allowsRotation = false
                mysteryBlock.physicsBody = body

                level.addChild(mysteryBlock)
            }

            let platform = Platform(texture: SKTexture(imageNamed: "platform\(worldNum)"))
            platform.position = CGPoint(
                x: x + platformSize.width / 2,
                y: -size.height / 8 - platformSize.height / 2
            )
            platform.size = platformSize

            let platBody = SKPhysicsBody(rectangleOf: platformSize)
            platBody.categoryBitMask = PhysicsCategory.platform
            platBody.mass = 3.0
            platBody.isDynamic = false
            platBody.allowsRotation = false
            platform.physicsBody = platBody

            level.addChild(platform)

            if let enemy {
                enemy.physicsBody?.categoryBitMask = PhysicsCategory.enemy
                enemy.position = CGPoint(x: platform.position.x, y: player.position.y)
                level.addChild(enemy)
            }

            if numPlatforms % 4 == 0 {
                x += size.width / 3
            } else {
                x += platformSize.width
            }
        }

        rectangles = level.children.filter {
            let cat = $0.physicsBody?.categoryBitMask
            return cat == PhysicsCategory.platform || cat == PhysicsCategory.block
        }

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

        physicsWorld.gravity = CGVector(dx: 0, dy: -size.height / 187.5)

        let sceneSize = frame.size
        player.size = CGSize(width: sceneSize.width / 4.5, height: sceneSize.height / 4)
        player.position = level.convert(CGPoint(x: 0, y: 0.05), from: self)
        level.addChild(player)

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

        let playerCenter = level.convert(player.position, to: player)
        let playerBody = SKPhysicsBody(
            rectangleOf: CGSize(width: player.size.width * 0.3, height: player.size.height),
            center: playerCenter
        )
        let mask = PhysicsCategory.platform | PhysicsCategory.level | PhysicsCategory.enemy | PhysicsCategory.block
        playerBody.categoryBitMask = PhysicsCategory.player
        playerBody.collisionBitMask = mask
        playerBody.contactTestBitMask = mask
        playerBody.allowsRotation = false
        playerBody.mass = 1.0
        player.physicsBody = playerBody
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

    /// Translates `node.parent` horizontally so `node` remains anchored at the horizontal center of the scene.
    private func center(on node: SKNode) {
        guard let parentNode = node.parent, let scene = node.scene else { return }
        let cameraPos = scene.convert(node.position, from: parentNode)
        parentNode.position = CGPoint(x: parentNode.position.x - cameraPos.x, y: parentNode.position.y)
    }

    /// Per-frame game loop: pauses if backgrounded, otherwise steps ``Player/action()``.
    override func update(_ currentTime: TimeInterval) {
        let appState = UIApplication.shared.applicationState
        if appState == .background || appState == .inactive {
            pauseGame()
        }
        if player.action(forKey: Player.actionDeathKey) != nil {
            return
        }
        player.action()
    }

    /// Resolves physics contacts between the player, enemies, bullets, blocks, and collectible items.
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
        let itemNode = node(for: PhysicsCategory.item)

        if playerNode != nil && platformNode != nil {
            return
        } else if playerNode != nil && levelNode != nil {
            return
        } else if let playerNode, let enemyNode {
            if playerNode.frame.origin.y >= enemyNode.position.y {
                if let moving = enemyNode as? MovingObject {
                    moving.death()
                    if let state { state.kills += 1 }
                }
                player.isStanding = false
                if player.currentState == .standing {
                    player.currentState = .idle
                }
            } else {
                player.death()
            }
        } else if let bullet = bulletNode as? Bullet {
            if let enemyNode {
                if let moving = enemyNode as? MovingObject {
                    moving.death()
                    if let state { state.kills += 1 }
                    bullet.removeFromParent()
                }
            } else {
                bullet.explode()
            }
            bullet.delegate?.removeBullet(bullet)
        } else if let playerNode, let blockNode {
            let centerOfPlayer = playerNode.position.x
            let bottomOfPlayer = playerNode.position.y
            let bottomOfBlock = blockNode.position.y - blockNode.frame.size.height / 2
            let leftOfBlock = blockNode.position.x - blockNode.frame.size.width / 2
            let rightOfBlock = blockNode.position.x + blockNode.frame.size.width / 2

            if centerOfPlayer >= leftOfBlock && centerOfPlayer <= rightOfBlock && bottomOfPlayer < bottomOfBlock {
                if let block = blockNode as? Block {
                    block.activateBlock()
                }
            }

            player.isStanding = false
            player.currentState = .idle
            player.removeAction(forKey: Player.actionJumpKey)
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

    /// Pauses the scene and broadcasts ``Foundation/Notification/Name/gameOver``.
    func gameOver() {
        view?.isPaused = true
        NotificationCenter.default.post(name: .gameOver, object: nil)
    }

    /// Pauses the scene and broadcasts ``Foundation/Notification/Name/gamePause``.
    func pauseGame() {
        view?.isPaused = true
        NotificationCenter.default.post(name: .gamePause, object: nil)
    }

    /// Stops all actions and removes child nodes before teardown.
    private func cleanUpGameScene() {
        for child in children {
            child.removeAllActions()
        }
        removeAllChildren()
        removeFromParent()
    }

    deinit {
        cleanUpGameScene()
    }
}
