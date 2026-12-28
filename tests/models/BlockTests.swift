//
//  BlockTests.swift
//  This is the End
//

import SpriteKit
import XCTest
@testable import AppLib

final class BlockTests: XCTestCase {
    func testMysteryBlockActivatesOnceAndMetalBlockDoesNotActivate() {
        let mystery = Block(color: .yellow, size: CGSize(width: 40, height: 40))
        mystery.type = .mystery
        XCTAssertFalse(mystery.isActivated)
        SoundEngine.shared.isMuted = true
        mystery.activateBlock()
        XCTAssertTrue(mystery.isActivated)
        // Second activation is a no-op.
        mystery.activateBlock()
        XCTAssertTrue(mystery.isActivated)

        let metal = Block(color: .gray, size: CGSize(width: 40, height: 40))
        metal.type = .metal
        metal.activateBlock()
        XCTAssertFalse(metal.isActivated)
        SoundEngine.shared.isMuted = false
    }

    func testPlatformInitializesAsSpriteNode() {
        let platform = Platform(color: .brown, size: CGSize(width: 120, height: 24))
        XCTAssertEqual(platform.size, CGSize(width: 120, height: 24))
    }
}
