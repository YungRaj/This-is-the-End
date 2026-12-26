//
//  SKNumberNode.swift
//  This is the End
//

import SpriteKit

/// Renders an integer value in the SpriteKit HUD using pixel-art digit textures (`0w`–`9w`).
///
/// Supports fixed-width zero-padding (used for Score) as well as compact left-aligned numbers
/// (used for World, Level, Lives, Health, and Coins), clamping safely to the available digit slots.
class SKNumberNode: SKSpriteNode {
    private let numberOfDigits: Int
    private let sizeOfDigit: CGSize
    private let shouldFillEmptyDigitsWithZeros: Bool

    /// The integer value displayed by this node; updating it refreshes all digit sprite textures.
    var number: Int {
        didSet {
            updateNode()
        }
    }

    /// Creates a new ``SKNumberNode`` with a fixed number of digit child sprites.
    /// - Parameters:
    ///   - number: Initial value to render.
    ///   - size: Total bounding size of the numeric display.
    ///   - position: Position within the parent ``GameInfoPanel``.
    ///   - sizeOfDigit: Size of each individual digit sprite.
    ///   - numberOfDigits: Total digit slots allocated (slot `0` serves as spacing padding).
    ///   - shouldFillEmptyDigitsWithZeros: If `true`, leading unused slots display `0w`; otherwise they remain blank.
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

    /// Returns the base-10 digit count of `value`.
    private func countNumberOfDigits(_ value: Int) -> Int {
        String(value).count
    }

    /// Populates child digit `SKSpriteNode`s horizontally across the node's width.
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

    /// Clears stale digit textures and assigns `0w`–`9w` textures for the current ``number``.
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
