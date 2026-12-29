//
//  WorldThemeTests.swift
//  This is the End
//

import CoreGraphics
import UIKit
import XCTest
@testable import AppLib

final class WorldThemeTests: XCTestCase {
    func testWorldThemesCoverAllSevenWorldsWithDistinctSkylines() {
        var skylines: [WorldTheme.Skyline] = []
        for world in 1...GameLevel.finalWorld {
            skylines.append(WorldTheme.forWorld(world).skyline)
        }
        XCTAssertEqual(skylines, [.cityWindows, .snowPeaks, .mesaRims, .treeline, .volcanic, .station, .craters])
        XCTAssertEqual(WorldTheme.forWorld(99).skyline, .cityWindows)
    }

    func testAllSevenWorldBackgroundsWrapCircularlyWithoutSeams() {
        for world in 1...GameLevel.finalWorld {
            let panels: [CGImage] = (1...3).compactMap { idx in
                UIImage(named: "background\(world)-\(idx).png")?.cgImage
            }
            XCTAssertEqual(panels.count, 3, "Expected 3 circular background panels for World \(world)")
            guard panels.count == 3 else { continue }

            for (a, b) in [(0, 1), (1, 2), (2, 0)] {
                let diff = edgeMeanDiff(left: panels[a], right: panels[b])
                XCTAssertLessThan(
                    diff,
                    2.0,
                    "World \(world) seam \(a + 1)|\(b + 1) has visible discontinuity (\(diff))"
                )
            }
        }
    }

    private func edgeMeanDiff(left: CGImage, right: CGImage) -> Double {
        let h = min(left.height, right.height)
        let cs = CGColorSpaceCreateDeviceRGB()

        func columnRGB(_ img: CGImage, x: Int) -> [UInt8] {
            var buf = [UInt8](repeating: 0, count: h * 4)
            let ctx = CGContext(
                data: &buf,
                width: 1,
                height: h,
                bitsPerComponent: 8,
                bytesPerRow: 4,
                space: cs,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )!
            if let strip = img.cropping(to: CGRect(x: x, y: 0, width: 1, height: h)) {
                ctx.draw(strip, in: CGRect(x: 0, y: 0, width: 1, height: h))
            }
            return buf
        }

        let colL = columnRGB(left, x: left.width - 1)
        let colR = columnRGB(right, x: 0)
        var sum = 0.0
        for y in 0..<h {
            let i = y * 4
            let dr = abs(Double(colL[i]) - Double(colR[i]))
            let dg = abs(Double(colL[i + 1]) - Double(colR[i + 1]))
            let db = abs(Double(colL[i + 2]) - Double(colR[i + 2]))
            sum += (dr + dg + db) / 3.0
        }
        return sum / Double(h)
    }
}
