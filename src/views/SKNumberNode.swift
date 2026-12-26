//
//  SKNumberNode.swift
//  This is the End
//

import SpriteKit

class SKNumberNode: SKSpriteNode {
    private let numberOfDigits: Int
    private let sizeOfDigit: CGSize
    private let shouldFillEmptyDigitsWithZeros: Bool

    var number: Int {
        didSet {
            updateNode()
        }
    }

    init(
        number: Int,
        size: CGSize,
        position: CGPoint,
        sizeOfDigit: CGSize,
        numberOfDigits: Int,
        shouldFillEmptyDigitsWithZeros: Bool
    ) {
        self.number = number
        self.sizeOfDigit = sizeOfDigit
        self.numberOfDigits = numberOfDigits
        self.shouldFillEmptyDigitsWithZeros = shouldFillEmptyDigitsWithZeros
        super.init(texture: nil, color: .clear, size: size)
        self.position = position
        setUpNumberNode()
    }

    required init?(coder aDecoder: NSCoder) {
        self.number = 0
        self.sizeOfDigit = .zero
        self.numberOfDigits = 0
        self.shouldFillEmptyDigitsWithZeros = false
        super.init(coder: aDecoder)
    }

    private func countNumberOfDigits(_ value: Int) -> Int {
        String(value).count
    }

    private func setUpNumberNode() {
        var x = -size.width / 2 + sizeOfDigit.width / 2
        for _ in 0..<max(0, numberOfDigits) {
            let digit = SKSpriteNode()
            digit.size = sizeOfDigit
            digit.position = CGPoint(x: x, y: 0)
            x += sizeOfDigit.width
            addChild(digit)
        }
        updateNode()
    }

    private func updateNode() {
        let childCount = children.count
        guard childCount > 1 else { return }

        for case let sprite as SKSpriteNode in children {
            sprite.texture = nil
        }

        var value = abs(number)
        let numDigits = countNumberOfDigits(value)

        if shouldFillEmptyDigitsWithZeros {
            for i in stride(from: childCount - 1, to: 0, by: -1) {
                if let sprite = children[i] as? SKSpriteNode {
                    let digitValue = value % 10
                    sprite.texture = SKTexture(imageNamed: "\(digitValue)w")
                    value /= 10
                }
            }
        } else {
            if value == 0 {
                if let sprite = children[1] as? SKSpriteNode {
                    sprite.texture = SKTexture(imageNamed: "0w")
                }
                return
            }

            var i = min(numDigits, childCount - 1)
            while value > 0 && i >= 1 {
                if let sprite = children[i] as? SKSpriteNode {
                    let digitValue = value % 10
                    sprite.texture = SKTexture(imageNamed: "\(digitValue)w")
                    value /= 10
                }
                i -= 1
            }
        }
    }
}
