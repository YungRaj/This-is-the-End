//
//  PlayerSettings.swift
//  This is the End
//

import Foundation

/// Persists user-configurable gameplay and audio settings using `NSSecureCoding`.
class PlayerSettings: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }

    override init() {
        super.init()
    }

    required init?(coder: NSCoder) {
        super.init()
    }

    func encode(with coder: NSCoder) {}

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
    func resetSettings() {}
}
