// Extracts exact original slanted-scanline alphabet glyphs (A-Y, 0-9) directly from the game's
// original title/button/HUD PNGs into `resources/imgs/font/font_<X>.png` (normalized to pure white
// #FFFFFF at uniform height so UIKit/CoreGraphics can tint them to any color with 100% fidelity).
import AppKit
import CoreGraphics

let repo = "/Users/ilhanraja/Downloads/Files/Code/This-is-the-End"
let outDir = "\(repo)/resources/imgs/font"
try! FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
let cs = CGColorSpaceCreateDeviceRGB()

func loadCG(_ rel: String) -> CGImage {
    let path = "\(repo)/\(rel)"
    guard let img = NSImage(contentsOfFile: path),
          let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("cannot load \(path)")
    }
    return cg
}

func savePNG(_ cg: CGImage, to path: String) {
    let rep = NSBitmapImageRep(cgImage: cg)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

/// Segments a single-line slanted scanline word PNG into individual letter images by un-slanting
/// column projections, then extracting the original slanted pixels for each letter cleanly.
func splitWord(_ cg: CGImage, expectedCount: Int, slant: Double = 0.24) -> [CGImage] {
    let W = cg.width, H = cg.height
    var px = [UInt8](repeating: 0, count: W * H * 4)
    let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))

    // Find vertical bounds of ink
    var topY = H, botY = -1
    for y in 0..<H {
        for x in 0..<W where px[(y * W + x) * 4 + 3] > 80 {
            if y < topY { topY = y }
            if y > botY { botY = y }
        }
    }
    let inkH = max(1, botY - topY + 1)

    // Project opaque pixels along the italic slant line: u = x + (y - topY) * slant
    // Because tops lean RIGHT, as y increases (going down), x shifts LEFT, so adding (y - topY)*slant aligns each letter vertically!
    let pad = Int(ceil(Double(inkH) * slant)) + 4
    let U = W + pad * 2
    var colCount = [Int](repeating: 0, count: U)
    for y in topY...botY {
        let shift = Double(y - topY) * slant
        for x in 0..<W where px[(y * W + x) * 4 + 3] > 80 {
            let u = Int(round(Double(x) + shift)) + pad
            if u >= 0 && u < U { colCount[u] += 1 }
        }
    }

    // Find contiguous runs in slanted projection
    var runs: [(Int, Int)] = []
    var u = 0
    while u < U {
        if colCount[u] > 0 {
            let s = u
            while u < U && colCount[u] > 0 { u += 1 }
            if u - s >= 3 { runs.append((s, u - 1)) }
        } else { u += 1 }
    }
    guard runs.count == expectedCount else {
        fatalError("splitWord expected \(expectedCount) letters, got \(runs.count): \(runs) (W=\(W), H=\(H))")
    }

    // Extract each letter's original slanted pixels (pure white #FFFFFF, preserving exact original alpha)
    let targetH = 110
    var results: [CGImage] = []
    for (u0, u1) in runs {
        var minX = W, maxX = -1
        for y in topY...botY {
            let shift = Double(y - topY) * slant
            for x in 0..<W where px[(y * W + x) * 4 + 3] > 80 {
                let uu = Int(round(Double(x) + shift)) + pad
                if uu >= u0 - 1 && uu <= u1 + 1 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                }
            }
        }
        let gw = max(1, maxX - minX + 1)
        let gh = inkH
        var gpx = [UInt8](repeating: 0, count: gw * gh * 4)
        for y in topY...botY {
            let shift = Double(y - topY) * slant
            for x in minX...maxX {
                let a = px[(y * W + x) * 4 + 3]
                guard a > 40 else { continue }
                let uu = Int(round(Double(x) + shift)) + pad
                if uu >= u0 - 1 && uu <= u1 + 1 {
                    let di = ((y - topY) * gw + (x - minX)) * 4
                    // Crisp white glyph preserving original anti-aliased edge
                    gpx[di] = 255; gpx[di + 1] = 255; gpx[di + 2] = 255; gpx[di + 3] = a > 120 ? 255 : a
                }
            }
        }
        let gctx = CGContext(data: &gpx, width: gw, height: gh, bitsPerComponent: 8, bytesPerRow: gw * 4,
                             space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let rawImg = gctx.makeImage()!

        // Rescale cleanly to uniform height = targetH
        let scale = Double(targetH) / Double(gh)
        let outW = max(1, Int(round(Double(gw) * scale)))
        let outCtx = CGContext(data: nil, width: outW, height: targetH, bitsPerComponent: 8, bytesPerRow: 0,
                               space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        outCtx.interpolationQuality = .high
        outCtx.draw(rawImg, in: CGRect(x: 0, y: 0, width: outW, height: targetH))
        results.append(outCtx.makeImage()!)
    }
    return results
}

func saveGlyph(_ cg: CGImage, name: String) {
    savePNG(cg, to: "\(outDir)/font_\(name).png")
}

// 1. Extract all 25 real letters directly from original repo PNGs!
let sources: [(file: String, letters: String, slant: Double)] = [
    ("resources/imgs/menu/title.png", "THISISTHEEND", 0.22),
    ("resources/imgs/buttons/play.png", "PLAY", 0.22),
    ("resources/imgs/buttons/back.png", "BACK", 0.22),
    ("resources/imgs/gameText/powerups.png", "POWERUPS", 0.22),
    ("resources/imgs/gameText/badges.png", "BADGES", 0.22),
    ("resources/imgs/buttons/stormSix_fire.png", "FIRE", 0.22),
    ("resources/imgs/buttons/stormSix_jump.png", "JUMP", 0.22),
    ("resources/imgs/buttons/quit.png", "QUIT", 0.22),
    ("resources/imgs/buttons/save.png", "SAVE", 0.22),
]

var extracted: [String: CGImage] = [:]
for src in sources {
    let chars = Array(src.letters)
    let imgs = splitWord(loadCG(src.file), expectedCount: chars.count, slant: src.slant)
    for (ch, img) in zip(chars, imgs) {
        let key = String(ch)
        if extracted[key] == nil {
            extracted[key] = img
            saveGlyph(img, name: key)
        }
    }
    print("Extracted \(src.letters) from \(src.file)")
}

// 2. Extract all 10 real digits 0-9 from gameText/0w..9w.png!
for d in 0...9 {
    let imgs = splitWord(loadCG("resources/imgs/gameText/\(d)w.png"), expectedCount: 1, slant: 0.22)
    extracted["\(d)"] = imgs[0]
    saveGlyph(imgs[0], name: "\(d)")
}
print("Extracted digits 0-9")

// 3. Craft matching 11-bar glyphs ONLY for Z and punctuation (- + & / ! ? . :) at exact 110px height!
func drawCustomGlyph(widthUnits: Double, rows: [[(Double, Double)]]) -> CGImage {
    let H = 110
    let unit = Double(H) / 11.0
    let slant = 0.22
    let totalSlant = slant * 10.0
    let W = max(1, Int(ceil((widthUnits + totalSlant) * unit)))
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    let barH = unit * 0.78
    let rad = barH * 0.45
    for row in 0..<11 {
        let rowSlant = slant * Double(10 - row)
        // CGContext origin is bottom-left
        let y = Double(10 - row) * unit + (unit - barH) * 0.5
        for (s0, s1) in rows[row] {
            let x0 = (rowSlant + s0) * unit
            let segW = (s1 - s0) * unit
            let rect = CGRect(x: x0, y: y, width: segW, height: barH)
            ctx.addPath(CGPath(roundedRect: rect, cornerWidth: min(rad, segW * 0.45), cornerHeight: rad, transform: nil))
            ctx.fillPath()
        }
    }
    return ctx.makeImage()!
}

let custom: [(String, Double, [[(Double, Double)]])] = [
    ("X", 7.0, [[(0,2.4),(4.6,7)],[(0.4,2.8),(4.2,6.6)],[(0.9,3.2),(3.8,6.1)],[(1.4,5.6)],[(1.9,5.1)],[(2.0,5.0)],[(1.9,5.1)],[(1.4,5.6)],[(0.9,3.2),(3.8,6.1)],[(0.4,2.8),(4.2,6.6)],[(0,2.4),(4.6,7)]]),
    ("Z", 7.0, [[(0,7)],[(0,7)],[(0,7)],[(4.2,6.8)],[(3.4,6.0)],[(2.5,5.1)],[(1.6,4.2)],[(0.7,3.3)],[(0,7)],[(0,7)],[(0,7)]]),
    ("dash", 4.5, [[],[],[],[],[(0,4.5)],[(0,4.5)],[(0,4.5)],[],[],[],[]]),
    ("plus", 6.0, [[],[],[(2.0,4.0)],[(2.0,4.0)],[(0,6)],[(0,6)],[(0,6)],[(2.0,4.0)],[(2.0,4.0)],[],[]]),
    ("amp", 7.5, [[(1.0,5.5)],[(0.5,6.0)],[(0.5,6.0)],[(0.5,2.6),(4.0,6.0)],[(0.8,5.6)],[(0.4,5.2)],[(0.2,6.8)],[(0,2.3),(4.2,7.0)],[(0,6.8)],[(0.3,7.2)],[(0.8,5.0),(5.3,7.5)]]),
    ("slash", 5.5, [[(3.5,5.5)],[(3.2,5.2)],[(2.9,4.9)],[(2.6,4.6)],[(2.3,4.3)],[(2.0,4.0)],[(1.7,3.7)],[(1.4,3.4)],[(1.0,3.0)],[(0.5,2.5)],[(0,2.0)]]),
    ("excl", 2.6, [[(0,2.6)],[(0,2.6)],[(0,2.6)],[(0,2.6)],[(0,2.6)],[(0,2.6)],[(0,2.6)],[],[(0,2.6)],[(0,2.6)],[(0,2.6)]]),
    ("quest", 7.0, [[(0.6,6.4)],[(0,7)],[(0,7)],[(4.7,7)],[(2.4,7)],[(2.4,6.4)],[(2.4,4.8)],[],[(2.4,4.8)],[(2.4,4.8)],[(2.4,4.8)]]),
    ("dot", 2.6, [[],[],[],[],[],[],[],[],[(0,2.6)],[(0,2.6)],[(0,2.6)]]),
    ("colon", 2.6, [[],[],[(0,2.6)],[(0,2.6)],[(0,2.6)],[],[],[(0,2.6)],[(0,2.6)],[(0,2.6)],[]]),
]
for (name, wU, rows) in custom {
    let img = drawCustomGlyph(widthUnits: wU, rows: rows)
    extracted[name] = img
    saveGlyph(img, name: name)
}

// 4. Render a contact sheet at /tmp/font_contact_sheet.png so we can visually verify every glyph!
let rowsOfKeys: [[String]] = [
    ["A","B","C","D","E","F","G","H","I","J","K","L","M"],
    ["N","O","P","Q","R","S","T","U","V","W","X","Y","Z"],
    ["0","1","2","3","4","5","6","7","8","9","dash","plus","amp","slash","excl","quest","dot","colon"],
]
let sheetW = 1600, sheetH = 440
let sctx = CGContext(data: nil, width: sheetW, height: sheetH, bitsPerComponent: 8, bytesPerRow: 0,
                     space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
sctx.setFillColor(CGColor(red: 0.12, green: 0.13, blue: 0.15, alpha: 1))
sctx.fill(CGRect(x: 0, y: 0, width: sheetW, height: sheetH))
for (rIdx, keys) in rowsOfKeys.enumerated() {
    var cx: CGFloat = 24
    let cy = CGFloat(sheetH - 125 - rIdx * 135)
    for k in keys {
        guard let g = extracted[k] else { continue }
        let drawH: CGFloat = 88
        let drawW = CGFloat(g.width) * (drawH / CGFloat(g.height))
        sctx.saveGState()
        sctx.clip(to: CGRect(x: cx, y: cy, width: drawW, height: drawH), mask: g)
        sctx.setFillColor(CGColor(red: 0, green: 1, blue: 0, alpha: 1))
        sctx.fill(CGRect(x: cx, y: cy, width: drawW, height: drawH))
        sctx.restoreGState()
        cx += drawW + 18
    }
}
savePNG(sctx.makeImage()!, to: "/tmp/font_contact_sheet.png")
print("Saved \(extracted.count) glyphs to \(outDir) and contact sheet to /tmp/font_contact_sheet.png")
