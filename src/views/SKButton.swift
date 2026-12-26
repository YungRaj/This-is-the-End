//
//  SKButton.swift
//  This is the End
//

import SpriteKit
import UIKit

class SKButton: SKSpriteNode {
    var contents: SKSpriteNode? {
        didSet {
            oldValue?.removeFromParent()
            if let contents {
                addChild(contents)
            }
        }
    }

    var isSelected: Bool = false {
        didSet {
            colorBlendFactor = isSelected ? 0.5 : 0.0
        }
    }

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

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        isSelected = false
        parent?.touchesEnded(touches, with: event)
        super.touchesEnded(touches, with: event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        isSelected = false
        parent?.touchesCancelled(touches, with: event)
        super.touchesCancelled(touches, with: event)
    }
}
