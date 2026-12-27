// Converts an AI-generated sprite sheet (frames in one row on a flat magenta #FF00FF background)
// into clean, transparent, equal-size animation frames for SpriteKit.
//
// Usage:
//   swift tools/process_sprite_sheet.swift <sheet.(jpg|png)> <outDir> <align:right|center> <targetHeightPx> <name1> <name2> ...
//
// Steps: chroma-key magenta (with JPEG-fringe cleanup) -> split frames by empty column gaps ->
// crop each frame -> paste onto a shared canvas (bottom-aligned, right- or center-aligned) ->
// downscale to the target height -> hard alpha threshold for crisp pixel-art edges.
import AppKit
import CoreGraphics

let args = CommandLine.arguments
guard args.count >= 6 else {
    print("usage: process_sprite_sheet <sheet> <outDir> <align> <targetHeight> <names...>")
    exit(1)
}
let sheetPath = args[1], outDir = args[2], align = args[3]
let targetH = Int(args[4]) ?? 160
let names = Array(args[5...])

guard let src = NSImage(contentsOfFile: sheetPath),
      let cg = src.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("cannot load \(sheetPath)") }
let W = cg.width, H = cg.height
var px = [UInt8](repeating: 0, count: W * H * 4)
let cs = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))

// 1. Chroma key: magenta-ish pixels (high R & B, low G) become transparent.
func isKey(_ r: Int, _ g: Int, _ b: Int) -> Bool {
    let mag = min(r, b)
    return mag > 120 && g < mag - 70 && abs(r - b) < 110
}
for i in stride(from: 0, to: px.count, by: 4) {
    let r = Int(px[i]), g = Int(px[i + 1]), b = Int(px[i + 2])
    if isKey(r, g, b) { px[i] = 0; px[i + 1] = 0; px[i + 2] = 0; px[i + 3] = 0 }
}
// Fringe cleanup: remove pinkish pixels that touch transparency (JPEG halo).
var cleaned = px
for y in 1..<(H - 1) {
    for x in 1..<(W - 1) {
        let i = (y * W + x) * 4
        guard px[i + 3] > 0 else { continue }
        let r = Int(px[i]), g = Int(px[i + 1]), b = Int(px[i + 2])
        let pinkish = min(r, b) > 90 && g < min(r, b) - 35
        guard pinkish else { continue }
        let touches = [(-1, 0), (1, 0), (0, -1), (0, 1)].contains { d in px[((y + d.1) * W + x + d.0) * 4 + 3] == 0 }
        if touches { cleaned[i] = 0; cleaned[i + 1] = 0; cleaned[i + 2] = 0; cleaned[i + 3] = 0 }
    }
}
px = cleaned
func opaque(_ x: Int, _ y: Int) -> Bool { px[(y * W + x) * 4 + 3] > 0 }

// 2. Split frames by runs of columns containing foreground.
var colHas = [Bool](repeating: false, count: W)
for x in 0..<W {
    var n = 0
    for y in 0..<H where opaque(x, y) { n += 1; if n > 2 { break } }
    colHas[x] = n > 2
}
var runs: [(Int, Int)] = []
var x = 0
while x < W {
    if colHas[x] {
        var e = x
        var gap = 0
        var j = x
        while j < W {
            if colHas[j] { e = j; gap = 0 } else { gap += 1; if gap > 14 { break } }
            j += 1
        }
        runs.append((x, e))
        x = e + 1
    } else { x += 1 }
}
runs = runs.filter { $0.1 - $0.0 > 25 }
// Keep the `names.count` widest runs, in left-to-right order.
if runs.count > names.count {
    runs = Array(runs.sorted { ($0.1 - $0.0) > ($1.1 - $1.0) }.prefix(names.count)).sorted { $0.0 < $1.0 }
}
guard runs.count == names.count else { fatalError("found \(runs.count) frames, expected \(names.count): \(runs)") }

// 3. Crop each frame to its bounding box.
struct Frame { let x0, y0, w, h: Int }
var frames: [Frame] = []
for (a, b) in runs {
    var top = H, bot = -1
    for yy in 0..<H { for xx in a...b where opaque(xx, yy) { top = min(top, yy); bot = max(bot, yy); break } }
    frames.append(Frame(x0: a, y0: top, w: b - a + 1, h: bot - top + 1))
}
let canvasW = frames.map(\.w).max()!, canvasH = frames.map(\.h).max()!
let scale = Double(targetH) / Double(canvasH)
let outW = max(1, Int((Double(canvasW) * scale).rounded())), outH = targetH

for (fi, f) in frames.enumerated() {
    // Paste onto a shared full-res canvas (memory row 0 = top of image).
    var canvas = [UInt8](repeating: 0, count: canvasW * canvasH * 4)
    let offX = align == "center" ? (canvasW - f.w) / 2 : (canvasW - f.w)
    let offY = canvasH - f.h // bottom-aligned
    for yy in 0..<f.h {
        for xx in 0..<f.w {
            let si = ((f.y0 + yy) * W + (f.x0 + xx)) * 4
            let di = ((offY + yy) * canvasW + (offX + xx)) * 4
            canvas[di] = px[si]; canvas[di + 1] = px[si + 1]; canvas[di + 2] = px[si + 2]; canvas[di + 3] = px[si + 3]
        }
    }
    // 4. Area-average downscale, then hard alpha threshold.
    var out = [UInt8](repeating: 0, count: outW * outH * 4)
    for oy in 0..<outH {
        for ox in 0..<outW {
            let sx0 = Int(Double(ox) / scale), sx1 = max(sx0 + 1, Int(Double(ox + 1) / scale))
            let sy0 = Int(Double(oy) / scale), sy1 = max(sy0 + 1, Int(Double(oy + 1) / scale))
            var r = 0, g = 0, b = 0, a = 0, n = 0
            for sy in sy0..<min(sy1, canvasH) {
                for sx in sx0..<min(sx1, canvasW) {
                    let i = (sy * canvasW + sx) * 4
                    n += 1
                    if canvas[i + 3] > 0 { r += Int(canvas[i]); g += Int(canvas[i + 1]); b += Int(canvas[i + 2]); a += 1 }
                }
            }
            let di = (oy * outW + ox) * 4
            if n > 0 && a * 2 >= n && a > 0 {
                out[di] = UInt8(r / a); out[di + 1] = UInt8(g / a); out[di + 2] = UInt8(b / a); out[di + 3] = 255
            }
        }
    }
    let octx = CGContext(data: &out, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: outW * 4,
                         space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let img = octx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: img)
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(names[fi] + ".png")
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
    print("wrote \(names[fi]).png \(outW)x\(outH)")
}
