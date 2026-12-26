//
//  PlayerSettings.swift
//  This is the End
//

import Foundation

class PlayerSettings: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }

    override init() {
        super.init()
    }

    required init?(coder: NSCoder) {
        super.init()
    }

    func encode(with coder: NSCoder) {}

    static func filePathForPlayerSettings() -> String {
        let docs = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        return (docs as NSString).appendingPathComponent("PlayerSettings")
    }

    static func loadPlayerSettings() -> PlayerSettings {
        if let data = try? Data(contentsOf: URL(fileURLWithPath: filePathForPlayerSettings())),
           let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClass: PlayerSettings.self, from: data) {
            return decoded
        }
        return PlayerSettings()
    }

    func savePlayerSettings() {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true) {
            try? data.write(to: URL(fileURLWithPath: Self.filePathForPlayerSettings()), options: .atomic)
        }
    }

    func removePlayerSettings() {
        if (try? FileManager.default.removeItem(atPath: Self.filePathForPlayerSettings())) != nil {
            resetSettings()
        }
    }

    func resetSettings() {}
}
