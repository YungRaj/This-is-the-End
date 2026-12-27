//
//  SKButton.swift
//  This is the End
//

import SpriteKit
import UIKit

/// An interactive SpriteKit button node used for on-screen gameplay controls (Left, Right, Jump, Fire, Pause).
///
/// Tracks pressed state via ``isSelected``, applies a visual highlight (`colorBlendFactor = 0.5`)
/// while pressed, and safely resets on both `touchesEnded` and `touchesCancelled`.
class SKButton: SKSpriteNode {
    /// Icon or symbol sprite displayed centered inside the button frame.
    var contents: SKSpriteNode? {
        didSet {
            oldValue?.removeFromParent()
            if let contents {
                addChild(contents)
            }
        }
    }

    /// `true` while the button is actively pressed; darkens the button texture as visual feedback.
    var isSelected: Bool = false {
        didSet {
            colorBlendFactor = isSelected ? 0.5 : 0.0
        }
    }

    /// Factory method creating a configured ``SKButton`` with background and centered child icon textures.
    /// - Parameters:
    ///   - texture: Background button texture.
    ///   - size: Outer button dimensions in scene points.
    ///   - childTexture: Foreground icon texture.
    ///   - childSize: Foreground icon dimensions in scene points.
    /// - Returns: A user-interaction-enabled ``SKButton``.
    static func button(
        texture: SKTexture?,
        size: CGSize,
        childTexture: SKTexture?,
        childSize: CGSize
    ) -> SKButton {
        let button = SKButton(texture: texture, color: .clear, size: size)
        let child = SKSpriteNode(texture: childTexture, color: .clear, size: childSize)
        button.contents = child
        button.isUserInteractionEnabled = true
        return button
    }

    /// Marks the button selected when a touch lands inside its frame and forwards the event to `parent`.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let parentNode = parent {
            for touch in touches {
                let point = touch.location(in: parentNode)
                if frame.contains(point) {
                    isSelected = true
                }
            }
            parentNode.touchesBegan(touches, with: event)
        }
        super.touchesBegan(touches, with: event)
    }

    /// Updates ``isSelected`` if a touch drags outside a slightly padded hit box so controls never stick.
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let parentNode = parent {
            let hitFrame = frame.insetBy(dx: -12, dy: -12)
            let stillInside = touches.contains { hitFrame.contains($0.location(in: parentNode)) }
            isSelected = stillInside
            parentNode.touchesMoved(touches, with: event)
        }
        super.touchesMoved(touches, with: event)
    }

    /// Clears ``isSelected`` when touches end and forwards the event to `parent`.
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        isSelected = false
        parent?.touchesEnded(touches, with: event)
        super.touchesEnded(touches, with: event)
    }

    /// Clears ``isSelected`` when touches are cancelled by the system and forwards the event to `parent`.
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        isSelected = false
        parent?.touchesCancelled(touches, with: event)
        super.touchesCancelled(touches, with: event)
    }
}
