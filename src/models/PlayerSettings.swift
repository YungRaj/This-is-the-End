//
//  PlayerSettings.swift
//  This is the End
//

import Foundation
import UIKit

/// Persists user-configurable gameplay, audio, and haptic settings using `NSSecureCoding`.
class PlayerSettings: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }

    private static let soundEnabledKey = "soundEnabled"
    private static let hapticsEnabledKey = "hapticsEnabled"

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
    }

    func encode(with coder: NSCoder) {
        coder.encode(soundEnabled, forKey: Self.soundEnabledKey)
        coder.encode(hapticsEnabled, forKey: Self.hapticsEnabledKey)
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
    }
}
