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

// 2. Extract frames via 2D connected components (4-connected flood-fill) so a trailing foot
// extending horizontally under the previous frame's gun barrel NEVER bleeds across frames!
var compId = [Int](repeating: 0, count: W * H)
struct Comp {
    let id: Int
    var count: Int
    var minX, maxX, minY, maxY: Int
    var sumX: Int
}
var comps: [Comp] = []
var queue = [Int]()
queue.reserveCapacity(8192)
var nextId = 1

for y in 0..<H {
    for x in 0..<W {
        let idx = y * W + x
        guard compId[idx] == 0 && px[idx * 4 + 3] > 0 else { continue }
        let cid = nextId
        nextId += 1
        compId[idx] = cid
        queue.removeAll(keepingCapacity: true)
        queue.append(idx)
        var head = 0
        var c = Comp(id: cid, count: 0, minX: x, maxX: x, minY: y, maxY: y, sumX: 0)
        while head < queue.count {
            let cur = queue[head]; head += 1
            let cx = cur % W, cy = cur / W
            c.count += 1
            c.sumX += cx
            if cx < c.minX { c.minX = cx }
            if cx > c.maxX { c.maxX = cx }
            if cy < c.minY { c.minY = cy }
            if cy > c.maxY { c.maxY = cy }
            let neighbors = [(cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)]
            for (nx, ny) in neighbors {
                guard nx >= 0 && nx < W && ny >= 0 && ny < H else { continue }
                let nidx = ny * W + nx
                if compId[nidx] == 0 && px[nidx * 4 + 3] > 0 {
                    compId[nidx] = cid
                    queue.append(nidx)
                }
            }
        }
        comps.append(c)
    }
}

// Keep the `names.count` largest connected components (the actual characters), sorted left-to-right.
// Also absorb any tiny disconnected speckles (e.g. a detached pixel) into the nearest major component.
let majorComps = Array(comps.sorted { $0.count > $1.count }.prefix(names.count)).sorted {
    ($0.sumX / max(1, $0.count)) < ($1.sumX / max(1, $1.count))
}
guard majorComps.count == names.count else {
    fatalError("found \(majorComps.count) connected components, expected \(names.count)")
}

// Map each component id to its target frame index (0..<names.count), ignoring tiny dust < 15px
// and absorbing small nearby parts (e.g. detached muzzle/visor pixel) into the closest major frame.
var compToFrame = [Int: Int]()
for (fi, mc) in majorComps.enumerated() { compToFrame[mc.id] = fi }
for c in comps where compToFrame[c.id] == nil && c.count >= 8 {
    let cx = c.sumX / max(1, c.count)
    let cy = (c.minY + c.maxY) / 2
    var bestFi = -1, bestDist = Int.max
    for (fi, mc) in majorComps.enumerated() {
        let dx = max(0, max(mc.minX - cx, cx - mc.maxX))
        let dy = max(0, max(mc.minY - cy, cy - mc.maxY))
        let d = dx * dx + dy * dy
        if d < bestDist { bestDist = d; bestFi = fi }
    }
    if bestFi >= 0 && bestDist <= 30 * 30 {
        compToFrame[c.id] = bestFi
    }
}

// 3. Compute tight bounding box for each frame (using only pixels belonging to that frame).
struct Frame { let x0, y0, w, h: Int }
var frames: [Frame] = []
for fi in 0..<names.count {
    var x0 = W, x1 = -1, y0 = H, y1 = -1
    for y in 0..<H {
        for x in 0..<W {
            if compToFrame[compId[y * W + x]] == fi {
                if x < x0 { x0 = x }
                if x > x1 { x1 = x }
                if y < y0 { y0 = y }
                if y > y1 { y1 = y }
            }
        }
    }
    frames.append(Frame(x0: x0, y0: y0, w: x1 - x0 + 1, h: y1 - y0 + 1))
}
let canvasW = frames.map(\.w).max()!, canvasH = frames.map(\.h).max()!
let scale = Double(targetH) / Double(canvasH)
let outW = max(1, Int((Double(canvasW) * scale).rounded())), outH = targetH

for (fi, f) in frames.enumerated() {
    // Paste ONLY pixels belonging to frame `fi` onto a shared full-res canvas.
    var canvas = [UInt8](repeating: 0, count: canvasW * canvasH * 4)
    let offX = align == "center" ? (canvasW - f.w) / 2 : (align == "left" ? 0 : (canvasW - f.w))
    let offY = canvasH - f.h // bottom-aligned
    for yy in 0..<f.h {
        for xx in 0..<f.w {
            let srcIdx = (f.y0 + yy) * W + (f.x0 + xx)
            guard compToFrame[compId[srcIdx]] == fi else { continue }
            let si = srcIdx * 4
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
