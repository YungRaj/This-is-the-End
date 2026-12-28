//
//  SoundEngineTests.swift
//  This is the End
//

import XCTest
@testable import AppLib

final class SoundEngineTests: XCTestCase {
    func testSoundEnginePlaysAllSFXWithoutCrashing() {
        SoundEngine.shared.isMuted = true
        for sfx in GameSFX.allCases {
            SoundEngine.shared.play(sfx)
        }
        SoundEngine.shared.isMuted = false
    }

    func testSoundEngineSynthesizesAllSevenWorldTracks() {
        let wasMuted = SoundEngine.shared.isMuted
        SoundEngine.shared.isMuted = true
        for world in 1...GameLevel.finalWorld {
            SoundEngine.shared.startMusic(forWorld: world)
        }
        SoundEngine.shared.stopMusic()
        SoundEngine.shared.isMuted = wasMuted
    }
}
