//
//  SoundEngine.swift
//  This is the End
//

import AVFoundation
import Foundation

/// Retro 16-bit SNES/Genesis-style procedural sound effects supported by ``SoundEngine``.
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
/// Pre-generates short mono 44.1 kHz `AVAudioPCMBuffer` waveforms for every ``GameSFX`` and
/// synthesizes 7 distinct, world-specific 5-channel 16-bit FM chiptune soundtracks
/// (FM lead, punchy slap bass, harmony arpeggio/pad, and 16-bit drum kit).
final class SoundEngine {
    /// Shared singleton audio engine.
    static let shared = SoundEngine()

    /// Master mute toggle (mutes both SFX and looping chiptune BGM).
    var isMuted: Bool = false {
        didSet {
            bgmPlayer.volume = isMuted ? 0.0 : 0.42
        }
    }

    private let sampleRate: Double = 44_100
    private let format: AVAudioFormat
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private let bgmPlayer = AVAudioPlayerNode()
    private var worldBGMBuffers: [Int: AVAudioPCMBuffer] = [:]
    private var currentBGMWorld: Int = 0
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
        bgmPlayer.volume = isMuted ? 0.0 : 0.42

        engine.mainMixerNode.outputVolume = 0.32
        ensureStarted()
    }

    /// Starts the looping 16-bit soundtrack for `world` (`1`–`7`), lazily synthesizing and caching
    /// the track on first play so switching worlds transitions cleanly to each world's signature theme.
    func startMusic(forWorld world: Int = 1) {
        let clampedWorld = min(7, max(1, world))
        let buffer: AVAudioPCMBuffer
        if let cached = worldBGMBuffers[clampedWorld] {
            buffer = cached
        } else if let synthesized = synthesizeWorldTrack(world: clampedWorld) {
            worldBGMBuffers[clampedWorld] = synthesized
            buffer = synthesized
        } else {
            return
        }

        ensureStarted()
        guard isStarted else { return }
        bgmPlayer.volume = isMuted ? 0.0 : 0.42

        if !isBGMRunning || currentBGMWorld != clampedWorld {
            bgmPlayer.stop()
            bgmPlayer.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
            bgmPlayer.play()
            currentBGMWorld = clampedWorld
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

    // MARK: - 5-Channel Genesis FM / SNES World Soundtrack Synthesizer

    private enum LeadTimbre {
        case glacierSynth  // Bright detuned 80s synth-pop lead
        case forestBrass   // Bright joyful brassy lead
        case neonFM        // Funky driving FM synth lead
        case desertReed    // Exotic Phrygian FM reed
        case lavaGuitar    // Heavy distorted FM lead
        case orbitalLead   // Sharp industrial cyberpunk FM lead
        case cosmicBell    // Soaring space-bell synth
    }

    private struct TrackSpec {
        let bpm: Double
        let timbre: LeadTimbre
        /// 64 sixteenth-note steps: MIDI note number (`0` = rest, `-1` = sustain previous note).
        let lead: [Int]
        /// 64 sixteenth-note steps: MIDI bass note (`0` = rest).
        let bass: [Int]
        /// 64 sixteenth-note steps: MIDI chord/arp shimmer note (`0` = rest).
        let arp: [Int]
        /// 16-step drum pattern repeated every bar: `K`=kick, `S`=snare, `H`=hat, `B`=kick+hat, `X`=snare+hat, `.`=rest.
        let drums: String
    }

    private func midiToFreq(_ note: Int) -> Double {
        440.0 * pow(2.0, Double(note - 69) / 12.0)
    }

    /// Returns the 16-bit FM soundtrack arrangement for `world` (`1`–`7`).
    private func trackSpec(forWorld world: Int) -> TrackSpec {
        switch world {
        case 2:
            // WORLD 2 — FROZEN PEAKS (B minor, 140 BPM, 8 bars / 128 steps)
            // Driving 80s new-wave octave synth bass (Bm -> Bm -> G -> A) + bright detuned poly-synth lead
            // (A-section syncopated riff + B-section soaring chorus) + sparkling chords + gated drums.
            return TrackSpec(
                bpm: 140,
                timbre: .glacierSynth,
                lead: [
                    // === A-SECTION (Bars 1-4): Punchy syncopated B-minor synth riff ===
                    // Bar 1 (Bm): F#5  F#5  D5  E5  F#5  A5  F#5  E5
                    78,  0, 78,  0, 74,  0, 76, 78,   -1,  0, 81,  0, 78,  0, 76,  0,
                    // Bar 2 (Bm): D5  B4  D5  E5  F#5  E5  D5  B4
                    74,  0, 71,  0, 74, 76, 78, -1,    0, 76, 74,  0, 71, -1,  0,  0,
                    // Bar 3 (G):  B5  B5  A5  G5  F#5  G5  A5  G5
                    83,  0, 83,  0, 81,  0, 79, 78,   -1,  0, 79,  0, 81,  0, 79,  0,
                    // Bar 4 (A):  E5  F#5  E5  D5  C#5  D5  E5  F#5
                    76,  0, 78,  0, 76, 74, 73, -1,    0, 74, 76,  0, 78, -1,  0,  0,

                    // === B-SECTION (Bars 5-8): Soaring synth-pop chorus ===
                    // Bar 5 (Bm): B5 (soar) -> A5 -> F#5 -> D5 -> E5 -> F#5
                    83, -1, -1,  0, 81,  0, 78, -1,    0, 74,  0, 76, 78, -1,  0,  0,
                    // Bar 6 (G):  G5 (soar) -> F#5 -> D5 -> B4 -> D5 -> G5
                    79, -1, -1,  0, 78,  0, 74, -1,    0, 71,  0, 74, 79, -1,  0,  0,
                    // Bar 7 (A):  A5 (soar) -> G5 -> E5 -> C#5 -> E5 -> A5
                    81, -1, -1,  0, 79,  0, 76, -1,    0, 73,  0, 76, 81, -1,  0,  0,
                    // Bar 8 (F#m -> A turnaround): F#5 -> E5 -> D5 -> C#5 -> D5 -> E5 -> F#5 -> A5
                    78,  0, 76,  0, 74,  0, 73,  0,   74,  0, 76,  0, 78,  0, 81,  0,
                ],
                bass: [
                    // Relentless pumping 80s new-wave octave synth bass (Bm -> Bm -> G -> A) x 2
                    // Bar 1 (Bm: B2=47, B3=59, A2=45)
                    47,  0, 47, 59,  0, 47, 59,  0,   47,  0, 59, 47, 45,  0, 47, 59,
                    // Bar 2 (Bm)
                    47,  0, 47, 59,  0, 47, 59,  0,   47, 47, 59,  0, 57,  0, 54, 47,
                    // Bar 3 (G: G2=43, G3=55)
                    43,  0, 43, 55,  0, 43, 55,  0,   43,  0, 55, 43, 47,  0, 50, 55,
                    // Bar 4 (A: A2=45, A3=57)
                    45,  0, 45, 57,  0, 45, 57,  0,   45, 45, 57,  0, 52,  0, 55, 57,
                    // Bar 5 (Bm)
                    47,  0, 47, 59,  0, 47, 59,  0,   47,  0, 59, 47, 45,  0, 47, 59,
                    // Bar 6 (G)
                    43,  0, 43, 55,  0, 43, 55,  0,   43,  0, 55, 43, 47,  0, 50, 55,
                    // Bar 7 (A)
                    45,  0, 45, 57,  0, 45, 57,  0,   45,  0, 57, 45, 49,  0, 52, 57,
                    // Bar 8 (F#m -> A)
                    42,  0, 42, 54,  0, 42, 54,  0,   45,  0, 45, 57, 49,  0, 52, 57,
                ],
                arp: [
                    // Sparkling 16th-note icy new-wave chord shimmer (Bm -> Bm -> G -> A) x 2
                    71, 74, 78, 83, 78, 74, 71, 74,   78, 83, 78, 74, 71, 74, 78, 74,
                    71, 74, 78, 83, 78, 74, 71, 74,   78, 83, 86, 83, 78, 74, 71, 78,
                    67, 71, 74, 79, 74, 71, 67, 71,   74, 79, 83, 79, 74, 71, 67, 74,
                    69, 73, 76, 81, 76, 73, 69, 73,   76, 81, 85, 81, 76, 73, 69, 76,
                    71, 74, 78, 83, 78, 74, 71, 74,   78, 83, 86, 83, 78, 74, 71, 78,
                    67, 71, 74, 79, 74, 71, 67, 71,   74, 79, 83, 79, 74, 71, 67, 74,
                    69, 73, 76, 81, 76, 73, 69, 73,   76, 81, 85, 81, 76, 73, 69, 76,
                    66, 69, 73, 78, 73, 69, 66, 69,   69, 73, 76, 81, 76, 73, 69, 73,
                ],
                drums: "BHHSXHBBBHHSXHXS"
            )

        case 4:
            // WORLD 4 — DEEP FOREST (Upbeat major-key groove: G major, 142 BPM)
            // Joyful, bouncy walking slap bass + bright brassy hook + upbeat off-beat chord stabs.
            return TrackSpec(
                bpm: 142,
                timbre: .forestBrass,
                lead: [
                    // Bar 1 (G): bouncy syncopated major hook
                    79, -1, 74,  0, 76, 79, 83, -1,   81, 79, 76, -1, 74, -1,  0,  0,
                    // Bar 2 (C -> D): playful upward hop
                    72, -1, 76,  0, 79, 81, 84, -1,   83, 81, 79, -1, 74, -1,  0,  0,
                    // Bar 3 (Em -> C): soaring triumphant turn
                    83, -1, 81, 79, 76, -1, 79, 83,   84, -1, 83, 81, 79, -1, 76,  0,
                    // Bar 4 (D7 -> G): snappy brass cadence
                    74, -1, 78,  0, 81, -1, 79, 78,   74, -1, 76, 78, 79, -1,  0,  0,
                ],
                bass: [
                    // Walking / slapping G major bass
                    43,  0, 55,  0, 47,  0, 50,  0,   52,  0, 50, 47, 43,  0, 47, 50,
                    48,  0, 60,  0, 52,  0, 55,  0,   50,  0, 57,  0, 54,  0, 50,  0,
                    40,  0, 52,  0, 47,  0, 52,  0,   48,  0, 55,  0, 52,  0, 48,  0,
                    50,  0, 54,  0, 57,  0, 54, 50,   43,  0, 47,  0, 50,  0, 55,  0,
                ],
                arp: [
                    // Bouncy off-beat major chord stabs
                     0,  0, 71,  0,  0,  0, 74,  0,    0,  0, 71,  0,  0,  0, 74, 71,
                     0,  0, 72,  0,  0,  0, 76,  0,    0,  0, 74,  0,  0,  0, 78, 74,
                     0,  0, 71,  0,  0,  0, 76,  0,    0,  0, 72,  0,  0,  0, 76, 72,
                     0,  0, 74,  0,  0,  0, 78,  0,    0,  0, 71,  0, 74,  0, 79,  0,
                ],
                drums: "BHHSBHXSBBHSXHXS"
            )

        case 3:
            // WORLD 3 — SCORCHED DESERT (D Phrygian Dominant, 124 BPM)
            return TrackSpec(
                bpm: 124,
                timbre: .desertReed,
                lead: [
                    74, -1, 75,  0, 78, -1, 79, 78,   75, 74, 70, -1, 74, -1,  0,  0,
                    79, -1, 81,  0, 82, -1, 81, 79,   78, 75, 74, -1,  0,  0, 75, 78,
                    81, -1, 79, 78, 75, -1, 78, 79,   75, 74, 70, 72, 74, -1,  0,  0,
                    75, -1, 74, 70, 69, -1, 70, 74,   75, 78, 79, 78, 74, -1,  0,  0,
                ],
                bass: [
                    38,  0, 38, 50,  0, 38, 45,  0,   38,  0, 39,  0, 38,  0, 45,  0,
                    39,  0, 39, 51,  0, 39, 46,  0,   38,  0, 38, 50,  0, 45, 44,  0,
                    43,  0, 43, 55,  0, 43, 50,  0,   39,  0, 39, 51,  0, 46, 45,  0,
                    38,  0, 45,  0, 39,  0, 42,  0,   38,  0, 38, 50, 38,  0, 45,  0,
                ],
                arp: [
                    62,  0, 66, 69,  0, 66, 62,  0,   63,  0, 66, 69,  0, 66, 63,  0,
                    63,  0, 67, 70,  0, 67, 63,  0,   62,  0, 66, 69,  0, 66, 62,  0,
                    67,  0, 70, 74,  0, 70, 67,  0,   63,  0, 67, 70,  0, 67, 63,  0,
                    62,  0, 66, 69, 63,  0, 66,  0,   62,  0, 66, 69, 74,  0, 69,  0,
                ],
                drums: "B.HSB.X.B.HSB.XH"
            )

        case 5:
            // WORLD 5 — MARS COLONY / MAGMA CAVERNS (E minor, 128 BPM)
            return TrackSpec(
                bpm: 128,
                timbre: .lavaGuitar,
                lead: [
                    64, -1, 67,  0, 71, -1, 70, 67,   64, -1, 62, 64, 67, -1,  0,  0,
                    71, -1, 74,  0, 76, -1, 74, 71,   70, -1, 67, -1, 64, -1,  0,  0,
                    76, -1, 74, 71, 70, -1, 67, 71,   74, -1, 71, 70, 67, -1,  0,  0,
                    64, 67, 70, 71, 74, -1, 71, 70,   67, -1, 62, -1, 64, -1,  0,  0,
                ],
                bass: [
                    40, 40,  0, 40, 43,  0, 47,  0,   40, 40,  0, 40, 46,  0, 43,  0,
                    36, 36,  0, 36, 40,  0, 43,  0,   38, 38,  0, 38, 42,  0, 45,  0,
                    40, 40,  0, 40, 47,  0, 46,  0,   43, 43,  0, 43, 45,  0, 47,  0,
                    36,  0, 38,  0, 40, 40, 47,  0,   46,  0, 43,  0, 40,  0, 40,  0,
                ],
                arp: [
                    52,  0, 59,  0, 55,  0, 59,  0,   52,  0, 58,  0, 55,  0, 59,  0,
                    48,  0, 55,  0, 52,  0, 55,  0,   50,  0, 57,  0, 54,  0, 57,  0,
                    52,  0, 59,  0, 55,  0, 58,  0,   55,  0, 62,  0, 59,  0, 62,  0,
                    48,  0, 50,  0, 52,  0, 59,  0,   58,  0, 55,  0, 52,  0, 59,  0,
                ],
                drums: "BK.SXH.BBK.SXH.S"
            )

        case 6:
            // WORLD 6 — ORBITAL STATION (C minor, 138 BPM)
            return TrackSpec(
                bpm: 138,
                timbre: .orbitalLead,
                lead: [
                    72, 75, 79,  0, 78, 79, 84, -1,   79, 75, 74, -1, 72, -1,  0,  0,
                    75, 79, 82,  0, 84, -1, 82, 79,   77, 75, 74, -1, 79, -1,  0,  0,
                    84, -1, 82, 79, 75, -1, 79, 82,   84, -1, 87, 84, 82, -1, 79,  0,
                    77, 75, 74, 72, 71, -1, 74, 79,   84, -1, 79, 75, 72, -1,  0,  0,
                ],
                bass: [
                    36, 48, 36, 48, 39, 51, 43, 55,   36, 48, 36, 48, 41, 53, 43, 55,
                    39, 51, 39, 51, 43, 55, 46, 58,   38, 50, 38, 50, 43, 55, 41, 53,
                    36, 48, 39, 51, 43, 55, 48, 60,   44, 56, 44, 56, 46, 58, 43, 55,
                    41, 53, 39, 51, 38, 50, 43, 55,   36, 48, 43, 55, 36, 48, 39, 43,
                ],
                arp: [
                    60, 63, 67, 72, 67, 63, 60, 67,   60, 65, 67, 72, 67, 65, 60, 63,
                    63, 67, 70, 75, 70, 67, 63, 70,   62, 67, 71, 74, 71, 67, 62, 67,
                    60, 63, 67, 72, 75, 72, 67, 63,   68, 72, 75, 79, 75, 72, 68, 72,
                    65, 68, 72, 75, 67, 71, 74, 79,   60, 63, 67, 72, 67, 63, 60,  0,
                ],
                drums: "BHHSXHHBBHHSXHXS"
            )

        case 7:
            // WORLD 7 — THE MOON (Cosmic finale: D minor -> F major, 134 BPM)
            return TrackSpec(
                bpm: 134,
                timbre: .cosmicBell,
                lead: [
                    74, -1, 77, -1, 81, -1, 79, 77,   76, -1, 77, 81, 86, -1,  0,  0,
                    84, -1, 81, 79, 77, -1, 79, 81,   76, -1, 74, 72, 74, -1,  0,  0,
                    81, -1, 84, -1, 86, -1, 88, 86,   84, -1, 81, -1, 79, -1, 77,  0,
                    76, -1, 79, -1, 81, -1, 85, -1,   86, -1, 81, 77, 74, -1,  0,  0,
                ],
                bass: [
                    38,  0, 50, 38,  0, 50, 38, 45,   41,  0, 53, 41,  0, 53, 41, 48,
                    46,  0, 58, 46,  0, 58, 46, 53,   45,  0, 57, 45,  0, 52, 45, 48,
                    41,  0, 53, 41,  0, 53, 41, 48,   48,  0, 60, 48,  0, 55, 48, 52,
                    45,  0, 57, 45, 49,  0, 61, 49,   38,  0, 50, 45, 38,  0, 50, 45,
                ],
                arp: [
                    62, 65, 69, 74, 69, 65, 62, 69,   65, 69, 72, 77, 72, 69, 65, 72,
                    70, 74, 77, 82, 77, 74, 70, 77,   69, 72, 76, 81, 76, 72, 69, 76,
                    65, 69, 72, 77, 81, 77, 72, 69,   72, 76, 79, 84, 79, 76, 72, 79,
                    69, 73, 76, 81, 85, 81, 76, 73,   62, 65, 69, 74, 77, 74, 69, 65,
                ],
                drums: "BHHSXHHBBHHSXHXX"
            )

        default:
            // WORLD 1 — NEON CITY (F minor funky synth-groove, 136 BPM)
            return TrackSpec(
                bpm: 136,
                timbre: .neonFM,
                lead: [
                    // Driving funky F-minor synth groove
                    77,  0, 75, 77, 80, -1, 77,  0,   75,  0, 72, 75, 77, -1,  0,  0,
                    77,  0, 75, 77, 82, -1, 80, 77,   75, -1, 72, -1, 70, -1,  0,  0,
                    80, -1, 77, 75, 72, -1, 75, 77,   80, -1, 82, 80, 77, -1, 75,  0,
                    72, 75, 77, 75, 72, 70, 68,  0,   72, -1, 75, 77, 77, -1,  0,  0,
                ],
                bass: [
                    // Iconic funky 16th-note Genesis slap bass
                    41,  0, 41, 53,  0, 44, 48,  0,   41,  0, 41, 53, 48,  0, 51, 53,
                    37,  0, 37, 49,  0, 41, 44,  0,   39,  0, 39, 51, 46,  0, 44, 46,
                    44,  0, 44, 56,  0, 48, 51,  0,   39,  0, 39, 51, 46,  0, 48, 51,
                    37,  0, 39,  0, 41,  0, 48,  0,   41, 41, 53,  0, 48,  0, 51, 53,
                ],
                arp: [
                    65,  0, 68, 72,  0, 68, 65,  0,   65,  0, 70, 72,  0, 70, 65,  0,
                    61,  0, 65, 68,  0, 65, 61,  0,   63,  0, 67, 70,  0, 67, 63,  0,
                    68,  0, 72, 75,  0, 72, 68,  0,   63,  0, 67, 70,  0, 67, 63,  0,
                    61,  0, 63,  0, 65,  0, 68, 72,   65,  0, 68, 72, 75,  0, 72,  0,
                ],
                drums: "BHHSXHHBBHHSXHXS"
            )
        }
    }

    /// Synthesizes a 5-channel Genesis FM / SNES chiptune loop for `world`.
    private func synthesizeWorldTrack(world: Int) -> AVAudioPCMBuffer? {
        let spec = trackSpec(forWorld: world)
        let stepDur = 60.0 / (spec.bpm * 4.0) // 16th note duration
        let steps = min(spec.lead.count, min(spec.bass.count, spec.arp.count))
        let stepFrames = Int(sampleRate * stepDur)
        let totalFrames = AVAudioFrameCount(steps * stepFrames)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = totalFrames

        // FM voice parameters per world timbre
        let modRatio: Double
        let modDepth: Double
        let leadGain: Double
        switch spec.timbre {
        case .glacierSynth: modRatio = 1.0; modDepth = 2.6; leadGain = 0.25 // bright punchy 80s new-wave detuned synth
        case .forestBrass:  modRatio = 1.0; modDepth = 2.1; leadGain = 0.21 // punchy bright 16-bit brass
        case .neonFM:       modRatio = 2.0; modDepth = 1.9; leadGain = 0.20 // funky synth lead
        case .desertReed:   modRatio = 3.0; modDepth = 2.2; leadGain = 0.19 // reedy exotic FM
        case .lavaGuitar:   modRatio = 1.5; modDepth = 3.4; leadGain = 0.20 // gritty distorted FM
        case .orbitalLead:  modRatio = 2.0; modDepth = 2.8; leadGain = 0.19 // sharp industrial FM
        case .cosmicBell:   modRatio = 3.0; modDepth = 2.0; leadGain = 0.21 // space chime-synth
        }

        let drumChars = Array(spec.drums)
        var leadPhase = 0.0, leadModPhase = 0.0, leadDetunePhase = 0.0
        var bassPhase = 0.0, bassModPhase = 0.0
        var arpPhase = 0.0
        var activeLeadFreq = 0.0
        var leadAge = 0.0
        var lfsr: UInt32 = 0xACE1
        var snareLP = 0.0

        for s in 0..<steps {
            let lNote = spec.lead[s]
            if lNote > 0 {
                activeLeadFreq = midiToFreq(lNote)
                leadAge = 0.0
            } else if lNote == 0 {
                activeLeadFreq = 0.0
            }

            let bNote = spec.bass[s]
            let bFreq = bNote > 0 ? midiToFreq(bNote) : 0.0
            let aNote = spec.arp[s]
            let aFreq = aNote > 0 ? midiToFreq(aNote) : 0.0

            let dChar = drumChars[s % drumChars.count]
            let hasKick = (dChar == "K" || dChar == "B")
            let hasSnare = (dChar == "S" || dChar == "X")
            let hasHat = (dChar == "H" || dChar == "B" || dChar == "X")

            for j in 0..<stepFrames {
                let idx = s * stepFrames + j
                let t = Double(j) / Double(stepFrames)
                let sec = Double(j) / sampleRate
                var mix = 0.0

                // 1. Channel 1 — 2-Operator 16-Bit FM Lead (with detuned 80s chorus layer on glacier synth)
                if activeLeadFreq > 0 {
                    leadAge += 1.0 / sampleRate
                    let vib = leadAge > 0.12 ? sin(2.0 * .pi * 5.8 * leadAge) * 0.0045 : 0.0
                    let f = activeLeadFreq * (1.0 + vib)
                    leadPhase += f / sampleRate
                    leadModPhase += (f * modRatio) / sampleRate
                    let attack = min(1.0, leadAge / 0.005)
                    let decay = exp(-leadAge * (spec.timbre == .glacierSynth ? 1.8 : 2.8))
                    let env = attack * (0.35 + 0.65 * decay)
                    let modEnv = exp(-leadAge * 4.5)
                    var fm = sin(2.0 * .pi * leadPhase + modDepth * (0.40 + 0.60 * modEnv) * sin(2.0 * .pi * leadModPhase))
                    if spec.timbre == .glacierSynth {
                        // Detuned second 80s new-wave saw oscillator (+6 cents) for lush synth lead
                        leadDetunePhase += (f * 1.0035) / sampleRate
                        let saw = 2.0 * (leadDetunePhase - floor(leadDetunePhase)) - 1.0
                        fm = fm * 0.62 + saw * 0.38
                    }
                    mix += fm * leadGain * env
                }

                // 2. Channel 2 — Punchy YM2612 Slap / Funk Bass
                if bFreq > 0 {
                    bassPhase += bFreq / sampleRate
                    bassModPhase += (bFreq * 2.0) / sampleRate
                    let bAttack = min(1.0, sec / 0.003)
                    let bEnv = bAttack * exp(-sec * 7.5)
                    let slapIndex = 2.6 * exp(-sec * 24.0) + 0.45
                    let bassWave = sin(2.0 * .pi * bassPhase + slapIndex * sin(2.0 * .pi * bassModPhase))
                    mix += bassWave * 0.30 * bEnv
                }

                // 3. Channel 3 — Shimmering Harmony / Arpeggio Chords
                if aFreq > 0 {
                    arpPhase += aFreq / sampleRate
                    let aEnv = min(1.0, sec / 0.005) * (1.0 - t * 0.72)
                    let p = arpPhase - floor(arpPhase)
                    // Crisp 25% pulse-width chiptune shimmer
                    let pulse = p < 0.25 ? 1.0 : -0.35
                    mix += pulse * 0.075 * aEnv
                }

                // 4. Channel 4 — Punchy 16-Bit Drum Kit (Kick + Gated Snare + Crisp Hi-Hat)
                if hasKick && sec < 0.11 {
                    let kt = sec / 0.11
                    let kFreq = 148.0 * pow(40.0 / 148.0, pow(kt, 0.55))
                    let kEnv = (1.0 - kt) * (1.0 - kt)
                    mix += sin(2.0 * .pi * kFreq * sec) * 0.36 * kEnv
                }
                if hasSnare || hasHat {
                    let bit = ((lfsr >> 0) ^ (lfsr >> 2) ^ (lfsr >> 3) ^ (lfsr >> 5)) & 1
                    lfsr = (lfsr >> 1) | (bit << 15)
                    let rawN = (lfsr & 1) == 0 ? 1.0 : -1.0
                    snareLP = snareLP * 0.55 + rawN * 0.45
                    if hasSnare && sec < 0.11 {
                        let st = sec / 0.11
                        let sEnv = pow(1.0 - st, 1.8)
                        let body = sin(2.0 * .pi * 185.0 * sec) * exp(-sec * 28.0) * 0.14
                        mix += (snareLP * 0.22 * sEnv) + body
                    }
                    if hasHat && sec < 0.042 {
                        let ht = sec / 0.042
                        let hEnv = (1.0 - ht) * (1.0 - ht)
                        let hp = rawN - snareLP // bright metallic top-end
                        mix += hp * 0.095 * hEnv
                    }
                }

                // Warm analog-style soft clip so the 5-channel mix glues together cleanly
                channel[idx] = Float(tanh(mix * 1.15) * 0.85)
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
