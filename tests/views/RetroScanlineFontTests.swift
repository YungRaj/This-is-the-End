//
//  RetroScanlineFontTests.swift
//  This is the End
//

import UIKit
import XCTest
@testable import AppLib

final class RetroScanlineFontTests: XCTestCase {
    func testRetroScanlineFontGlyphsAndRendering() {
        let letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        let digits = "0123456789"
        let punctKeys = ["dash", "plus", "amp", "slash", "excl", "quest", "dot", "colon"]
        let allKeys = letters.map(String.init) + digits.map(String.init) + punctKeys

        for key in allKeys {
            XCTAssertNotNil(
                UIImage(named: "font_\(key).png"),
                "Missing bundled RetroScanlineFont glyph font_\(key).png"
            )
        }

        let banner = RetroScanlineFont.render("FIELD MANUAL 1-7!", height: 32)
        XCTAssertGreaterThan(banner.size.width, 100)
        XCTAssertEqual(banner.size.height, 32, accuracy: 1.0)

        let iv = RetroScanlineFont.imageView("SOUND FX: ON", height: 24, color: .white)
        XCTAssertNotNil(iv.image)
        XCTAssertGreaterThan(iv.bounds.width, 50)
    }
}
