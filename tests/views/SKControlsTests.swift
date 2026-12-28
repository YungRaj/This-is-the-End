//
//  SKControlsTests.swift
//  This is the End
//

import SpriteKit
import XCTest
@testable import AppLib

final class SKControlsTests: XCTestCase {
    func testSKNumberNodeHandlesEdgeCasesWithoutCrashing() {
        let node = SKNumberNode(
            number: 0,
            size: CGSize(width: 100, height: 20),
            position: .zero,
            sizeOfDigit: CGSize(width: 20, height: 20),
            numberOfDigits: 4,
            shouldFillEmptyDigitsWithZeros: false
        )
        XCTAssertEqual(node.children.count, 4)

        node.number = 100
        node.number = 9
        node.number = 999_999
        node.number = -42
        node.number = 0

        let zeroPadded = SKNumberNode(
            number: 42,
            size: CGSize(width: 100, height: 20),
            position: .zero,
            sizeOfDigit: CGSize(width: 20, height: 20),
            numberOfDigits: 5,
            shouldFillEmptyDigitsWithZeros: true
        )
        zeroPadded.number = 7
        XCTAssertEqual(zeroPadded.children.count, 5)
    }

    func testCheckCollisionDetectsOverlap() {
        let a = SKSpriteNode(color: .white, size: CGSize(width: 100, height: 100))
        let b = SKSpriteNode(color: .white, size: CGSize(width: 50, height: 50))

        a.position = .zero
        b.position = CGPoint(x: 10, y: 0)
        XCTAssertTrue(checkCollision(a, b))

        b.position = CGPoint(x: 200, y: 0)
        XCTAssertFalse(checkCollision(a, b))
    }

    func testSKButtonResetsOnTouchCancel() {
        let button = SKButton.button(
            texture: nil,
            size: CGSize(width: 50, height: 50),
            childTexture: nil,
            childSize: CGSize(width: 30, height: 30)
        )
        button.isSelected = true
        XCTAssertTrue(button.isSelected)

        button.touchesCancelled([], with: nil)
        XCTAssertFalse(button.isSelected)
    }
}
