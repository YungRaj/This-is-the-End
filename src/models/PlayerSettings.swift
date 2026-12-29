//
//  PlayerSettings.swift
//  This is the End
//

import Foundation
import UIKit

/// Gameplay difficulty preset persisted in ``PlayerSettings``.
enum GameDifficulty: Int, CaseIterable {
    case normal = 0
    case veteran = 1
    case nightmare = 2

    var displayName: String {
        switch self {
        case .normal: return "NORMAL"
        case .veteran: return "VETERAN"
        case .nightmare: return "NIGHTMARE"
        }
    }

    /// Multiplier applied to enemy max HP on spawn.
    var enemyHPMultiplier: Double {
        switch self {
        case .normal: return 1.0
        case .veteran: return 1.35
        case .nightmare: return 1.65
        }
    }

    /// Multiplier applied to spike, environmental, and contact hazard damage.
    var hazardDamageMultiplier: Double {
        switch self {
        case .normal: return 1.0
        case .veteran: return 1.25
        case .nightmare: return 1.50
        }
    }

    /// Multiplier applied to enemy projectile speed.
    var projectileSpeedMultiplier: CGFloat {
        switch self {
        case .normal: return 1.0
        case .veteran: return 1.18
        case .nightmare: return 1.35
        }
    }

    /// Whether remaining health carries over between levels instead of refilling to max HP.
    var carriesOverHealth: Bool {
        self != .normal
    }

    /// Cycles to the next difficulty tier (`NORMAL` -> `VETERAN` -> `NIGHTMARE` -> `NORMAL`).
    func next() -> GameDifficulty {
        let all = Self.allCases
        return all[(rawValue + 1) % all.count]
    }

    func scaledEnemyHP(_ base: Int32) -> Int32 {
        max(1, Int32((Double(base) * enemyHPMultiplier).rounded()))
    }

    func scaledHazardDamage(_ base: Int32) -> Int32 {
        max(1, Int32((Double(base) * hazardDamageMultiplier).rounded()))
    }
}

/// Persists user-configurable gameplay, audio, and haptic settings using `NSSecureCoding`.
class PlayerSettings: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }

    private static let soundEnabledKey = "soundEnabled"
    private static let hapticsEnabledKey = "hapticsEnabled"
    private static let difficultyKey = "difficulty"

    /// Shared live settings instance loaded from disk on first access.
    static let shared: PlayerSettings = {
        let loaded = loadPlayerSettings()
        SoundEngine.shared.isMuted = !loaded.soundEnabled
        return loaded
    }()

    /// Whether 16-bit procedural sound effects are enabled.
    var soundEnabled: Bool = true {
        didSet {
            SoundEngine.shared.isMuted = !soundEnabled
        }
    }

    /// Whether tactile haptic feedback is enabled on impacts, stomps, and jump pads.
    var hapticsEnabled: Bool = true

    /// Selected campaign difficulty (`NORMAL`, `VETERAN`, or `NIGHTMARE`).
    var difficulty: GameDifficulty = .normal

    override init() {
        super.init()
    }

    required init?(coder: NSCoder) {
        super.init()
        if coder.containsValue(forKey: Self.soundEnabledKey) {
            soundEnabled = coder.decodeBool(forKey: Self.soundEnabledKey)
        }
        if coder.containsValue(forKey: Self.hapticsEnabledKey) {
            hapticsEnabled = coder.decodeBool(forKey: Self.hapticsEnabledKey)
        }
        if coder.containsValue(forKey: Self.difficultyKey) {
            difficulty = GameDifficulty(rawValue: coder.decodeInteger(forKey: Self.difficultyKey)) ?? .normal
        }
    }

    func encode(with coder: NSCoder) {
        coder.encode(soundEnabled, forKey: Self.soundEnabledKey)
        coder.encode(hapticsEnabled, forKey: Self.hapticsEnabledKey)
        coder.encode(difficulty.rawValue, forKey: Self.difficultyKey)
    }

    /// Triggers a tactile impact haptic if ``hapticsEnabled`` is `true`.
    func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    /// Returns the file path for the archived `PlayerSettings` file in `NSDocumentDirectory`.
    static func filePathForPlayerSettings() -> String {
        let docs = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        return (docs as NSString).appendingPathComponent("PlayerSettings")
    }

    /// Loads saved settings from disk, or returns a fresh default ``PlayerSettings`` instance if none exists.
    static func loadPlayerSettings() -> PlayerSettings {
        if let data = try? Data(contentsOf: URL(fileURLWithPath: filePathForPlayerSettings())),
           let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClass: PlayerSettings.self, from: data) {
            return decoded
        }
        return PlayerSettings()
    }

    /// Archives and atomically writes the current settings to disk.
    func savePlayerSettings() {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true) {
            try? data.write(to: URL(fileURLWithPath: Self.filePathForPlayerSettings()), options: .atomic)
        }
    }

    /// Deletes the saved settings file from disk and resets in-memory values to defaults.
    func removePlayerSettings() {
        if (try? FileManager.default.removeItem(atPath: Self.filePathForPlayerSettings())) != nil {
            resetSettings()
        }
    }

    /// Resets all preferences to their default values.
    func resetSettings() {
        soundEnabled = true
        hapticsEnabled = true
        difficulty = .normal
    }
}
