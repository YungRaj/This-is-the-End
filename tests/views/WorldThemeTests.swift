//
//  WorldThemeTests.swift
//  This is the End
//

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
}
