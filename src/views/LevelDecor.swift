//
//  LevelDecor.swift
//  This is the End
//

import SpriteKit
import UIKit

/// Populates a ``GameScene`` with multi-layer 16-bit parallax silhouettes, world-themed scenic props
/// (neon streetlamps, directional jump-pad arrows, cargo barrels, canyon outcrops, orbital conduits),
/// and drifting ambient atmosphere particles — all purely visual (`physicsBody = nil`) so they never
/// obstruct Storm Six.
enum LevelDecor {
    /// Builds a scrolling parallax midground layer (`zPosition = -7`) sized to cover the entire level.
    /// Returns the container node so ``GameScene`` can translate it at `0.45×` horizontal camera speed.
    static func buildParallaxMidground(
        world: Int,
        levelWidth: CGFloat,
        viewportSize: CGSize
    ) -> SKNode {
        let container = SKNode()
        container.zPosition = -7

        let silhouetteColor: SKColor
        let accentColor: SKColor
        switch world {
        case 2:
            silhouetteColor = SKColor(red: 0.24, green: 0.12, blue: 0.08, alpha: 0.72)
            accentColor = SKColor(red: 0.85, green: 0.45, blue: 0.18, alpha: 0.45)
        case 3:
            silhouetteColor = SKColor(red: 0.07, green: 0.13, blue: 0.22, alpha: 0.78)
            accentColor = SKColor(red: 0.15, green: 0.85, blue: 1.0, alpha: 0.55)
        default:
            silhouetteColor = SKColor(red: 0.07, green: 0.08, blue: 0.16, alpha: 0.78)
            accentColor = SKColor(red: 0.15, green: 0.92, blue: 0.85, alpha: 0.55)
        }

        let baseY = -viewportSize.height * 0.52
        var cursorX: CGFloat = -viewportSize.width * 0.6
        let totalSpan = levelWidth * 0.75 + viewportSize.width * 1.5
        var idx = 0

        while cursorX < totalSpan {
            let hash = (idx * 37 + world * 13) % 5
            let bWidth = viewportSize.width * (0.11 + CGFloat(hash) * 0.025)
            let bHeight = viewportSize.height * (0.28 + CGFloat((idx * 23 + 3) % 6) * 0.065)

            let building = SKSpriteNode(color: silhouetteColor, size: CGSize(width: bWidth, height: bHeight))
            building.position = CGPoint(x: cursorX + bWidth * 0.5, y: baseY + bHeight * 0.5)
            container.addChild(building)

            if world == 1 {
                // Lit retro pixel windows on neon city skyscrapers.
                let cols = max(2, Int(bWidth / 16))
                let rows = max(2, Int(bHeight / 22))
                for r in 0..<rows {
                    for c in 0..<cols where ((r * 7 + c * 11 + idx) % 3) != 0 {
                        let win = SKSpriteNode(
                            color: ((r + c + idx) % 4 == 0) ? .yellow : accentColor,
                            size: CGSize(width: 4, height: 6)
                        )
                        win.alpha = 0.6
                        let wx = -bWidth * 0.36 + CGFloat(c) * (bWidth * 0.72 / CGFloat(max(1, cols - 1)))
                        let wy = -bHeight * 0.35 + CGFloat(r) * (bHeight * 0.70 / CGFloat(max(1, rows - 1)))
                        win.position = CGPoint(x: wx, y: wy)
                        building.addChild(win)
                    }
                }
            } else if world == 3 {
                // Glowing cyan orbital deck strip + blinking red navigation beacon.
                let strip = SKSpriteNode(color: accentColor, size: CGSize(width: bWidth * 0.85, height: 3))
                strip.position = CGPoint(x: 0, y: bHeight * 0.35)
                building.addChild(strip)
                if idx % 2 == 0 {
                    let beacon = SKSpriteNode(color: .red, size: CGSize(width: 5, height: 5))
                    beacon.position = CGPoint(x: 0, y: bHeight * 0.5 + 3)
                    beacon.run(SKAction.repeatForever(SKAction.sequence([
                        SKAction.fadeAlpha(to: 0.2, duration: 0.6),
                        SKAction.fadeAlpha(to: 1.0, duration: 0.6),
                    ])))
                    building.addChild(beacon)
                }
            } else {
                // Canyon mesa rim highlight.
                let rim = SKSpriteNode(color: accentColor, size: CGSize(width: bWidth, height: 4))
                rim.position = CGPoint(x: 0, y: bHeight * 0.5 - 2)
                building.addChild(rim)
            }

            cursorX += bWidth + viewportSize.width * 0.025
            idx += 1
        }

        return container
    }

    /// Populates street-level scenic props (`zPosition = -2`, non-colliding) along platforms,
    /// jump pads, and hazards to make every screen feel rich and alive.
    static func populateStreetProps(
        in levelNode: SKNode,
        levelData: GameLevel,
        tileSize: CGSize,
        gridOrigin: CGPoint
    ) {
        let world = levelData.world

        // 1. Place scenic streetlamps / canyon totems / orbital conduits along platforms every ~5 tiles.
        for span in levelData.platforms where span.length >= 4 {
            let floorTopY = gridOrigin.y + CGFloat(span.row + 1) * tileSize.height
            var offset = 2
            while offset < span.length - 1 {
                let col = span.col + offset
                let x = gridOrigin.x + (CGFloat(col) + 0.5) * tileSize.width
                if offset % 2 == 0 {
                    addLampOrBeacon(in: levelNode, at: CGPoint(x: x, y: floorTopY), tileSize: tileSize, world: world)
                } else {
                    addBackgroundCrateCluster(in: levelNode, at: CGPoint(x: x, y: floorTopY), tileSize: tileSize, world: world)
                }
                offset += 5
            }
        }

        // 2. Add animated neon upward chevrons above every Jump Pad so shortcuts pop visually!
        for jp in levelData.jumpPads {
            let x = gridOrigin.x + (CGFloat(jp.col) + 0.5) * tileSize.width
            let y = gridOrigin.y + CGFloat(jp.row + 2) * tileSize.height
            let arrow = SKLabelNode(fontNamed: "Courier-Bold")
            arrow.text = "▲"
            arrow.fontSize = max(14, tileSize.height * 0.9)
            arrow.fontColor = .green
            arrow.alpha = 0.8
            arrow.position = CGPoint(x: x, y: y)
            arrow.zPosition = -2
            arrow.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: 0, y: tileSize.height * 0.9, duration: 0.55),
                    SKAction.fadeAlpha(to: 0.15, duration: 0.55),
                ]),
                SKAction.moveBy(x: 0, y: -tileSize.height * 0.9, duration: 0.0),
                SKAction.fadeAlpha(to: 0.85, duration: 0.1),
            ])))
            levelNode.addChild(arrow)
        }

        // 3. Add subtle glowing warning markers near floor hazards.
        for hazard in levelData.hazards {
            let x = gridOrigin.x + (CGFloat(hazard.col) + CGFloat(hazard.length) * 0.5) * tileSize.width
            let y = gridOrigin.y + CGFloat(hazard.row) * tileSize.height + tileSize.height * 1.4
            let glow = SKSpriteNode(
                color: SKColor(red: 1.0, green: 0.15, blue: 0.15, alpha: 0.25),
                size: CGSize(width: tileSize.width * CGFloat(hazard.length) * 0.9, height: tileSize.height * 0.6)
            )
            glow.position = CGPoint(x: x, y: y - tileSize.height * 0.8)
            glow.zPosition = -1
            glow.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.12, duration: 0.45),
                SKAction.fadeAlpha(to: 0.35, duration: 0.45),
            ])))
            levelNode.addChild(glow)
        }
    }

    private static func addLampOrBeacon(in parent: SKNode, at floorPos: CGPoint, tileSize: CGSize, world: Int) {
        let poleH = tileSize.height * 3.8
        let poleW = max(3.5, tileSize.width * 0.06)
        let poleColor: SKColor = world == 2
            ? SKColor(red: 0.42, green: 0.28, blue: 0.18, alpha: 0.85)
            : SKColor(red: 0.24, green: 0.28, blue: 0.38, alpha: 0.85)
        let glowColor: SKColor = world == 2 ? .orange : (world == 3 ? .cyan : SKColor(red: 0.2, green: 0.95, blue: 1.0, alpha: 1.0))

        let pole = SKSpriteNode(color: poleColor, size: CGSize(width: poleW, height: poleH))
        pole.position = CGPoint(x: floorPos.x, y: floorPos.y + poleH * 0.5)
        pole.zPosition = -3
        parent.addChild(pole)

        let bulb = SKSpriteNode(color: glowColor, size: CGSize(width: poleW * 3.0, height: poleW * 1.6))
        bulb.position = CGPoint(x: floorPos.x, y: floorPos.y + poleH)
        bulb.zPosition = -2
        parent.addChild(bulb)

        let halo = SKShapeNode(circleOfRadius: tileSize.height * 1.15)
        halo.fillColor = glowColor.withAlphaComponent(0.14)
        halo.strokeColor = .clear
        halo.position = bulb.position
        halo.zPosition = -3
        halo.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.55, duration: 1.1),
            SKAction.fadeAlpha(to: 1.0, duration: 1.1),
        ])))
        parent.addChild(halo)
    }

    private static func addBackgroundCrateCluster(in parent: SKNode, at floorPos: CGPoint, tileSize: CGSize, world: Int) {
        let crateW = tileSize.width * 0.38
        let crateH = tileSize.height * 1.25
        let baseColor: SKColor = world == 2
            ? SKColor(red: 0.38, green: 0.22, blue: 0.12, alpha: 0.72)
            : (world == 3
                ? SKColor(red: 0.16, green: 0.26, blue: 0.36, alpha: 0.72)
                : SKColor(red: 0.20, green: 0.22, blue: 0.30, alpha: 0.72))

        let crate = SKSpriteNode(color: baseColor, size: CGSize(width: crateW, height: crateH))
        crate.position = CGPoint(x: floorPos.x, y: floorPos.y + crateH * 0.5)
        crate.zPosition = -3
        parent.addChild(crate)

        let stripe = SKSpriteNode(
            color: world == 2 ? .orange : .cyan,
            size: CGSize(width: crateW * 0.8, height: 2.5)
        )
        stripe.alpha = 0.45
        stripe.position = CGPoint(x: 0, y: crateH * 0.2)
        crate.addChild(stripe)
    }
}
