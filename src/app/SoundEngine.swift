//
//  SoundEngine.swift
//  This is the End
//

import AVFoundation
import Foundation

/// Retro 16-bit SNES-style procedural sound effects supported by ``SoundEngine``.
enum GameSFX: CaseIterable {
    case jump
    case shoot
    case rifleShoot
    case coin
    case powerUp
    case stomp
    case enemyHit
    case explosion
    case hurt
    case jumpPad
    case checkpoint
    case crumble
    case levelComplete
}

/// Zero-dependency 16-bit procedural audio synthesizer powered by `AVAudioEngine`.
///
/// Pre-generates short mono 44.1 kHz `AVAudioPCMBuffer` waveforms (square, triangle, and filtered
/// noise) for every ``GameSFX`` and plays them through a 6-voice rotating `AVAudioPlayerNode` pool
/// so gunfire, coin chimes, and explosions overlap cleanly at 60 FPS.
final class SoundEngine {
    /// Shared singleton audio engine.
    static let shared = SoundEngine()

    /// Master mute toggle (mutes both SFX and looping chiptune BGM).
    var isMuted: Bool = false {
        didSet {
            bgmPlayer.volume = isMuted ? 0.0 : 0.35
        }
    }

    private let sampleRate: Double = 44_100
    private let format: AVAudioFormat
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private let bgmPlayer = AVAudioPlayerNode()
    private var bgmBuffer: AVAudioPCMBuffer?
    private var isBGMRunning: Bool = false
    private var nextVoice: Int = 0
    private var buffers: [GameSFX: AVAudioPCMBuffer] = [:]
    private var isStarted: Bool = false

    private init() {
        self.format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        buildAllBuffers()
        setupEngine()
    }

    /// Plays `sfx` on the next available voice in the rotating player pool.
    func play(_ sfx: GameSFX) {
        guard !isMuted, let buffer = buffers[sfx] else { return }
        ensureStarted()
        guard isStarted, !players.isEmpty else { return }

        let player = players[nextVoice]
        nextVoice = (nextVoice + 1) % players.count
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    private func setupEngine() {
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif

        for _ in 0..<6 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            players.append(node)
        }
        engine.attach(bgmPlayer)
        engine.connect(bgmPlayer, to: engine.mainMixerNode, format: format)
        bgmPlayer.volume = isMuted ? 0.0 : 0.35
        bgmBuffer = synthesizeChiptuneLoop()

        engine.mainMixerNode.outputVolume = 0.28
        ensureStarted()
    }

    /// Starts the looping 16-bit retro action chiptune track if not already playing.
    func startMusic() {
        guard let bgmBuffer else { return }
        ensureStarted()
        guard isStarted else { return }
        bgmPlayer.volume = isMuted ? 0.0 : 0.35
        if !isBGMRunning {
            bgmPlayer.stop()
            bgmPlayer.scheduleBuffer(bgmBuffer, at: nil, options: .loops, completionHandler: nil)
            bgmPlayer.play()
            isBGMRunning = true
        } else if !bgmPlayer.isPlaying {
            bgmPlayer.play()
        }
    }

    /// Pauses or resumes the background chiptune loop.
    func setMusicPaused(_ paused: Bool) {
        guard isBGMRunning else { return }
        if paused {
            bgmPlayer.pause()
        } else if isStarted {
            bgmPlayer.play()
        }
    }

    /// Stops the background chiptune loop cleanly.
    func stopMusic() {
        bgmPlayer.stop()
        isBGMRunning = false
    }

    /// Synthesizes an upbeat 4-bar 16-bit SNES-style action bass + arpeggio loop (132 BPM).
    private func synthesizeChiptuneLoop() -> AVAudioPCMBuffer? {
        let stepDur = 0.1136 // 16th note @ ~132 BPM
        let bassPattern: [Double] = [
            110.0, 110.0, 130.81, 110.0, 146.83, 110.0, 164.81, 146.83,
            87.31, 87.31, 110.0, 87.31, 130.81, 110.0, 98.0, 110.0,
            98.0, 98.0, 123.47, 98.0, 146.83, 123.47, 130.81, 123.47,
            82.41, 82.41, 110.0, 123.47, 164.81, 146.83, 130.81, 123.47,
        ]
        let leadPattern: [Double] = [
            440.0, 0, 523.25, 0, 659.25, 587.33, 523.25, 440.0,
            349.23, 0, 440.0, 0, 523.25, 440.0, 392.0, 440.0,
            392.0, 0, 493.88, 0, 587.33, 523.25, 493.88, 392.0,
            329.63, 0, 440.0, 493.88, 659.25, 0, 587.33, 493.88,
        ]
        let steps = bassPattern.count
        let stepFrames = Int(sampleRate * stepDur)
        let totalFrames = AVAudioFrameCount(steps * stepFrames)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = totalFrames

        var bassPhase = 0.0
        var leadPhase = 0.0
        for s in 0..<steps {
            let bFreq = bassPattern[s]
            let lFreq = leadPattern[s]
            for j in 0..<stepFrames {
                let idx = s * stepFrames + j
                let t = Double(j) / Double(stepFrames)
                let env = Float(1.0 - t * 0.65)
                bassPhase += bFreq / sampleRate
                var sample = sampleWave(.triangle, phase: bassPhase) * 0.24 * env
                if lFreq > 0 {
                    leadPhase += lFreq / sampleRate
                    sample += sampleWave(.square, phase: leadPhase) * 0.09 * Float(1.0 - t * 0.85)
                }
                channel[idx] = sample
            }
        }
        return buffer
    }

    private func ensureStarted() {
        guard !isStarted else { return }
        do {
            try engine.start()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    private func buildAllBuffers() {
        buffers[.jump] = synthesizeSweep(startFreq: 240, endFreq: 660, duration: 0.13, wave: .square, gain: 0.35)
        buffers[.shoot] = synthesizeSweep(startFreq: 980, endFreq: 280, duration: 0.08, wave: .square, gain: 0.32)
        buffers[.rifleShoot] = synthesizeSweep(startFreq: 1320, endFreq: 210, duration: 0.11, wave: .sawtooth, gain: 0.38)
        buffers[.coin] = synthesizeNotes([(987.77, 0.06), (1318.51, 0.14)], wave: .square, gain: 0.32)
        buffers[.powerUp] = synthesizeNotes(
            [(523.25, 0.06), (659.25, 0.06), (783.99, 0.06), (1046.50, 0.16)],
            wave: .square,
            gain: 0.35
        )
        buffers[.stomp] = synthesizeSweep(startFreq: 180, endFreq: 540, duration: 0.11, wave: .triangle, gain: 0.45)
        buffers[.enemyHit] = synthesizeSweep(startFreq: 420, endFreq: 140, duration: 0.07, wave: .square, gain: 0.35)
        buffers[.explosion] = synthesizeNoiseBurst(duration: 0.28, gain: 0.48)
        buffers[.hurt] = synthesizeSweep(startFreq: 340, endFreq: 110, duration: 0.20, wave: .sawtooth, gain: 0.42)
        buffers[.jumpPad] = synthesizeSweep(startFreq: 220, endFreq: 1080, duration: 0.22, wave: .triangle, gain: 0.44)
        buffers[.checkpoint] = synthesizeNotes(
            [(587.33, 0.07), (739.99, 0.07), (880.00, 0.18)],
            wave: .triangle,
            gain: 0.38
        )
        buffers[.crumble] = synthesizeNoiseBurst(duration: 0.12, gain: 0.28)
        buffers[.levelComplete] = synthesizeNotes(
            [(523.25, 0.09), (659.25, 0.09), (783.99, 0.09), (1046.50, 0.12), (1318.51, 0.26)],
            wave: .square,
            gain: 0.36
        )
    }

    private enum Wave {
        case square
        case triangle
        case sawtooth
    }

    private func sampleWave(_ wave: Wave, phase: Double) -> Float {
        let p = phase - floor(phase)
        switch wave {
        case .square:
            return p < 0.5 ? 1.0 : -1.0
        case .triangle:
            return Float(4.0 * abs(p - 0.5) - 1.0)
        case .sawtooth:
            return Float(2.0 * p - 1.0)
        }
    }

    private func synthesizeSweep(
        startFreq: Double,
        endFreq: Double,
        duration: Double,
        wave: Wave,
        gain: Float
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        let total = Double(frameCount)
        for i in 0..<Int(frameCount) {
            let t = Double(i) / total
            let freq = startFreq + (endFreq - startFreq) * t
            phase += freq / sampleRate
            let env = Float(1.0 - t)
            channel[i] = sampleWave(wave, phase: phase) * gain * env
        }
        return buffer
    }

    private func synthesizeNotes(
        _ notes: [(Double, Double)],
        wave: Wave,
        gain: Float
    ) -> AVAudioPCMBuffer? {
        let totalDuration = notes.reduce(0.0) { $0 + $1.1 }
        let frameCount = AVAudioFrameCount(sampleRate * totalDuration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var cursor = 0
        for (freq, dur) in notes {
            let count = Int(sampleRate * dur)
            var phase = 0.0
            for j in 0..<count where cursor < Int(frameCount) {
                let t = Double(j) / max(1.0, Double(count))
                phase += freq / sampleRate
                let env = Float(min(1.0, (1.0 - t) * 1.4))
                channel[cursor] = sampleWave(wave, phase: phase) * gain * env
                cursor += 1
            }
        }
        return buffer
    }

    private func synthesizeNoiseBurst(duration: Double, gain: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var lfsr: UInt32 = 0xACE1
        var lowpass: Float = 0
        let total = Double(frameCount)
        for i in 0..<Int(frameCount) {
            let bit = ((lfsr >> 0) ^ (lfsr >> 2) ^ (lfsr >> 3) ^ (lfsr >> 5)) & 1
            lfsr = (lfsr >> 1) | (bit << 15)
            let raw: Float = (lfsr & 1) == 0 ? 1.0 : -1.0
            lowpass = lowpass * 0.72 + raw * 0.28
            let t = Double(i) / total
            let env = Float((1.0 - t) * (1.0 - t))
            channel[i] = lowpass * gain * env
        }
        return buffer
    }
}
