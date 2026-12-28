// Renders small SNES-style projectile sprites from ASCII pixel grids (10x scale, nearest-neighbor).
// (Enemy character art is produced by tools/process_sprite_sheet.swift from painted sprite sheets.)
//
// Usage: swift tools/make_projectile_sprites.swift resources/imgs/char
import AppKit
import CoreGraphics

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let scale = 10

let palette: [Character: (UInt8, UInt8, UInt8)] = [
    "K": (58, 58, 58),     // outline (matches existing art)
    "D": (28, 30, 48),     // navy / deep shadow
    "G": (110, 110, 118),  // mid gray
    "L": (176, 176, 184),  // light gray
    "W": (255, 255, 255),
    "R": (230, 30, 40),
    "B": (30, 120, 255),   // siren blue / deep ice blue
    "C": (0, 229, 255),    // neon cyan
    "Y": (255, 215, 0),
    "O": (255, 140, 0),
    "b": (160, 215, 255),  // icy blue
    "i": (220, 245, 255),  // frost white-blue
    "T": (130, 75, 35),    // vulture brown
    "U": (185, 120, 60),   // light brown
    "p": (235, 150, 150),  // bald pink head
    "S": (205, 140, 105),  // sandworm hide
    "s": (160, 95, 70),    // sandworm rings
    "y": (240, 215, 120),  // sand
    "o": (200, 160, 80),   // dark sand
]

func render(_ name: String, _ rows: [String]) {
    let w = rows.map(\.count).max() ?? 0
    let h = rows.count
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: nil, width: w * scale, height: h * scale, bitsPerComponent: 8,
                              bytesPerRow: 0, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    ctx.clear(CGRect(x: 0, y: 0, width: w * scale, height: h * scale))
    for (y, row) in rows.enumerated() {
        for (x, ch) in row.enumerated() {
            guard let c = palette[ch] else { continue }
            ctx.setFillColor(CGColor(red: CGFloat(c.0) / 255, green: CGFloat(c.1) / 255, blue: CGFloat(c.2) / 255, alpha: 1))
            ctx.fill(CGRect(x: x * scale, y: (h - 1 - y) * scale, width: scale, height: scale))
        }
    }
    guard let img = ctx.makeImage() else { return }
    let rep = NSBitmapImageRep(cgImage: img)
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name + ".png")
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    print("wrote \(url.lastPathComponent) \(w * scale)x\(h * scale)")
}

// Sentry turret plasma bolt (faces left).
render("sentryTurret_bolt", [
    "..KKKKKK",
    ".KCYYYYK",
    "KCYWWWYK",
    ".KCYYYYK",
    "..KKKKKK",
])

// Cyborg trooper plasma bolt (faces left).
render("plasma_bolt", [
    "...KKKKKK",
    "..KCCCCCK",
    ".KCWWWWCK",
    "KCWWWWWCK",
    ".KCWWWWCK",
    "..KCCCCCK",
    "...KKKKKK",
])
