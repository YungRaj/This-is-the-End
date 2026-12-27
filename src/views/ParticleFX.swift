//
//  ParticleFX.swift
//  This is the End
//

import SpriteKit
import UIKit

/// Lightweight retro pixel-square particle bursts for crisp 60 FPS arcade combat and movement feedback.
enum ParticleFX {
    /// Spawns a snappy muzzle-flash burst at the barrel of Storm Six's weapon.
    static func spawnMuzzleFlash(in parent: SKNode, at pos: CGPoint, facing: CGFloat, isRifle: Bool) {
        let color: SKColor = isRifle ? .cyan : .yellow
        let flash = SKSpriteNode(color: color, size: CGSize(width: isRifle ? 14 : 9, height: isRifle ? 8 : 6))
        flash.position = pos
        flash.zPosition = 12
        parent.addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: facing * 6, y: 0, duration: 0.06),
                SKAction.fadeOut(withDuration: 0.06),
                SKAction.scale(to: 1.5, duration: 0.06),
            ]),
            SKAction.removeFromParent(),
        ]))
    }

    /// Spawns golden pixel sparks when a coin is collected.
    static func spawnCoinBurst(in parent: SKNode, at pos: CGPoint) {
        spawnRadialSparks(
            in: parent,
            at: pos,
            count: 7,
            colors: [.yellow, .orange, .white],
            pixelSize: 4.5,
            radius: 26,
            duration: 0.28
        )
    }

    /// Spawns flying brown wood splinters when a destructible crate shatters.
    static func spawnWoodSplinters(in parent: SKNode, at pos: CGPoint) {
        let brown = SKColor(red: 0.62, green: 0.38, blue: 0.16, alpha: 1)
        let tan = SKColor(red: 0.80, green: 0.56, blue: 0.28, alpha: 1)
        spawnRadialSparks(
            in: parent,
            at: pos,
            count: 10,
            colors: [brown, tan, .orange],
            pixelSize: 6.5,
            radius: 42,
            duration: 0.36
        )
    }

    /// Spawns fiery embers and sparks when an enemy or Boss V explodes.
    static func spawnExplosionSparks(in parent: SKNode, at pos: CGPoint, isBoss: Bool = false) {
        spawnRadialSparks(
            in: parent,
            at: pos,
            count: isBoss ? 22 : 12,
            colors: [.orange, .yellow, .red, .white],
            pixelSize: isBoss ? 8.0 : 5.5,
            radius: isBoss ? 80 : 45,
            duration: isBoss ? 0.55 : 0.34
        )
    }

    /// Spawns an expanding neon-green boost ring when launching off a jump pad.
    static func spawnJumpPadRings(in parent: SKNode, at pos: CGPoint) {
        let ring = SKShapeNode(circleOfRadius: 10)
        ring.strokeColor = .green
        ring.lineWidth = 3.0
        ring.fillColor = .clear
        ring.position = pos
        ring.zPosition = 12
        parent.addChild(ring)
        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 3.4, duration: 0.26),
                SKAction.fadeOut(withDuration: 0.26),
            ]),
            SKAction.removeFromParent(),
        ]))
        spawnRadialSparks(
            in: parent,
            at: pos,
            count: 8,
            colors: [.green, .cyan, .white],
            pixelSize: 4.5,
            radius: 34,
            duration: 0.26
        )
    }

    /// Spawns a vertical cyan energy beam burst when activating a mid-level checkpoint.
    static func spawnCheckpointBeam(in parent: SKNode, at pos: CGPoint) {
        let beam = SKSpriteNode(color: .cyan, size: CGSize(width: 14, height: 180))
        beam.alpha = 0.85
        beam.position = CGPoint(x: pos.x, y: pos.y + 70)
        beam.zPosition = 11
        parent.addChild(beam)
        beam.run(SKAction.sequence([
            SKAction.group([
                SKAction.scaleX(to: 2.4, duration: 0.32),
                SKAction.fadeOut(withDuration: 0.32),
            ]),
            SKAction.removeFromParent(),
        ]))
        spawnRadialSparks(
            in: parent,
            at: pos,
            count: 10,
            colors: [.cyan, .green, .white],
            pixelSize: 5.0,
            radius: 40,
            duration: 0.35
        )
    }

    /// Spawns subtle dust puffs beneath Storm Six's boots on landing or crumbling bridges.
    static func spawnDustPuff(in parent: SKNode, at pos: CGPoint, color: SKColor = SKColor(white: 0.85, alpha: 0.85)) {
        spawnRadialSparks(
            in: parent,
            at: pos,
            count: 5,
            colors: [color],
            pixelSize: 4.0,
            radius: 18,
            duration: 0.22
        )
    }

    private static func spawnRadialSparks(
        in parent: SKNode,
        at pos: CGPoint,
        count: Int,
        colors: [SKColor],
        pixelSize: CGFloat,
        radius: CGFloat,
        duration: TimeInterval
    ) {
        for i in 0..<count {
            let angle = (CGFloat(i) / CGFloat(max(1, count))) * (.pi * 2) + CGFloat.random(in: -0.25...0.25)
            let dist = radius * CGFloat.random(in: 0.55...1.15)
            let spark = SKSpriteNode(
                color: colors[i % colors.count],
                size: CGSize(width: pixelSize, height: pixelSize)
            )
            spark.position = pos
            spark.zPosition = 14
            parent.addChild(spark)

            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: duration)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: duration)
            let shrink = SKAction.scale(to: 0.2, duration: duration)
            spark.run(SKAction.sequence([
                SKAction.group([move, fade, shrink]),
                SKAction.removeFromParent(),
            ]))
        }
    }
}
