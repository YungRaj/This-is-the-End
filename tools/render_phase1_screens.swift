// Generates pixel-locked animated frames for the Main Menu (mm1..mm11), Loading Screen (ls1..ls21),
// and Launch Screen (@1x/@2x/@3x) from their painted 16-bit key art.
import AppKit
import CoreGraphics

let args = CommandLine.arguments
guard args.count >= 5 else {
    print("usage: render_phase1_screens <mmSrc> <launchSrc> <lsSrc> <repoRoot>")
    exit(1)
}
let mmSrc = args[1], launchSrc = args[2], lsSrc = args[3], root = args[4]

func loadCG(_ path: String) -> CGImage {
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

func makeCanvas(width: Int, height: Int, base: CGImage, draw: (CGContext) -> Void) -> CGImage {
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.interpolationQuality = .high
    ctx.draw(base, in: CGRect(x: 0, y: 0, width: width, height: height))
    draw(ctx)
    return ctx.makeImage()!
}

let W = 2208, H = 1245
let origTitleCG = loadCG("\(root)/resources/imgs/menu/title.png")
let origLsCG = loadCG("\(root)/tools/art_sources/original_8bit/loadingScreen/ls1.png")

// Extract the exact original black scanline "LOADING..." text from original ls1.png (top-left region).
func extractOriginalLoadingText() -> CGImage {
    let rw = Int(Double(origLsCG.width) * 0.392)
    let rh = Int(Double(origLsCG.height) * 0.165)
    let crop = origLsCG.cropping(to: CGRect(x: 0, y: 0, width: rw, height: rh))!
    var px = [UInt8](repeating: 0, count: rw * rh * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    let c = CGContext(data: &px, width: rw, height: rh, bitsPerComponent: 8, bytesPerRow: rw * 4,
                      space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(crop, in: CGRect(x: 0, y: 0, width: rw, height: rh))
    // Keep only dark scanline text pixels (original LOADING... is black on gray wall).
    for i in stride(from: 0, to: px.count, by: 4) {
        let r = Int(px[i]), g = Int(px[i + 1]), b = Int(px[i + 2])
        if r < 45 && g < 45 && b < 45 {
            // Crisp dark-steel / black with subtle highlight readability
            px[i] = 18; px[i + 1] = 22; px[i + 2] = 26; px[i + 3] = 255
        } else {
            px[i] = 0; px[i + 1] = 0; px[i + 2] = 0; px[i + 3] = 0
        }
    }
    return c.makeImage()!
}
let origLoadingTextCG = extractOriginalLoadingText()

/// Seamlessly erases an area by sampling each horizontal row's median sky color from the clean
/// far-left margin (eliminating any single-star/dither streak) and feathering the edges smoothly.
func seamlessCover(_ ctx: CGContext, base: CGImage, rect: CGRect, addStars: Bool) {
    let bw = base.width, bh = base.height
    var px = [UInt8](repeating: 0, count: bw * bh * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    let bctx = CGContext(data: &px, width: bw, height: bh, bitsPerComponent: 8, bytesPerRow: bw * 4,
                         space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    bctx.draw(base, in: CGRect(x: 0, y: 0, width: bw, height: bh))

    let x0 = Int(rect.minX), x1 = Int(rect.maxX)
    let y0 = Int(rect.minY), y1 = Int(rect.maxY)
    let sx0 = max(0, Int(0.005 * Double(bw)))
    let sx1 = min(bw - 1, Int(0.045 * Double(bw)))
    let featherY = 24.0

    for y in y0..<y1 {
        let by = max(0, min(bh - 1, bh - 1 - Int(Double(y) * Double(bh) / Double(H))))
        var rs: [Int] = [], gs: [Int] = [], bs: [Int] = []
        for sx in stride(from: sx0, through: sx1, by: max(1, (sx1 - sx0) / 16)) {
            let li = (by * bw + sx) * 4
            rs.append(Int(px[li])); gs.append(Int(px[li + 1])); bs.append(Int(px[li + 2]))
        }
        rs.sort(); gs.sort(); bs.sort()
        let mid = rs.count / 2
        let r = CGFloat(rs[mid]) / 255.0
        let g = CGFloat(gs[mid]) / 255.0
        let b = CGFloat(bs[mid]) / 255.0
        let distEdgeY = min(Double(y - y0), Double(y1 - 1 - y))
        let alpha = CGFloat(min(1.0, max(0.0, distEdgeY / featherY)))
        ctx.setFillColor(CGColor(red: r, green: g, blue: b, alpha: alpha))
        ctx.fill(CGRect(x: CGFloat(x0), y: CGFloat(y), width: CGFloat(x1 - x0), height: 1.5))
    }
    if addStars {
        ctx.setFillColor(CGColor(red: 0.92, green: 0.94, blue: 1.0, alpha: 0.72))
        for (fx, fy) in [(0.12, 0.78), (0.31, 0.85), (0.55, 0.82), (0.76, 0.74), (0.88, 0.86), (0.42, 0.25), (0.64, 0.32)] as [(CGFloat, CGFloat)] {
            ctx.fill(CGRect(x: rect.minX + rect.width * fx, y: rect.minY + rect.height * fy, width: 4, height: 4))
        }
    }
}

/// Clones a textured concrete patch from `srcRect` into `dstRect` (in base image pixel space) so
/// erasing text on a weathered wall leaves 100% natural concrete grain with zero flat rectangle!
func clonePatch(_ ctx: CGContext, base: CGImage, srcNorm: CGRect, dstRect: CGRect) {
    let bw = CGFloat(base.width), bh = CGFloat(base.height)
    let crop = CGRect(
        x: srcNorm.minX * bw,
        y: (1.0 - srcNorm.maxY) * bh,
        width: srcNorm.width * bw,
        height: srcNorm.height * bh
    )
    if let patch = base.cropping(to: crop) {
        ctx.draw(patch, in: dstRect)
    }
}

func drawOriginalTitle(_ ctx: CGContext, base: CGImage, coverRect: CGRect, titleRect: CGRect) {
    ctx.saveGState()
    seamlessCover(ctx, base: base, rect: coverRect, addStars: true)
    ctx.interpolationQuality = .none
    ctx.draw(origTitleCG, in: titleRect)
    ctx.restoreGState()
}

// 1. Launch screens (@1x, @2x, @3x) — composite exact original scanline title directly onto clean starry sky!
let launchCG = loadCG(launchSrc)
let launch2208 = makeCanvas(width: W, height: H, base: launchCG) { ctx in
    ctx.interpolationQuality = .none
    ctx.draw(origTitleCG, in: CGRect(x: CGFloat(W) * 0.16, y: CGFloat(H) * 0.785, width: CGFloat(W) * 0.60, height: CGFloat(H) * 0.115))
}
savePNG(launch2208, to: "\(root)/resources/imgs/backgrounds/launchscreen.png")
savePNG(launch2208, to: "\(root)/resources/imgs/backgrounds/launchscreen@2x.png")
savePNG(launch2208, to: "\(root)/resources/imgs/backgrounds/launchscreen@3x.png")
print("wrote launchscreen (@1x/@2x/@3x)")

// 2. Main Menu mm1..mm11 (clean scanline title + twinkling stars + subtle NVG/eye pulse + rolling tumbleweed)
let mmCG = loadCG(mmSrc)
let stars: [(CGFloat, CGFloat, Int)] = [
    (0.06, 0.90, 0), (0.28, 0.92, 3), (0.52, 0.94, 6), (0.66, 0.88, 2),
    (0.82, 0.93, 8), (0.94, 0.89, 5), (0.21, 0.72, 4), (0.76, 0.78, 9),
]
for i in 1...11 {
    let f = i - 1
    let frame = makeCanvas(width: W, height: H, base: mmCG) { ctx in
        // Composite exact original neon-green scanline title directly onto clean empty starry sky (zero seam!)
        ctx.interpolationQuality = .none
        ctx.draw(origTitleCG, in: CGRect(x: CGFloat(W) * 0.20, y: CGFloat(H) * 0.76, width: CGFloat(W) * 0.48, height: CGFloat(H) * 0.098))
        // Twinkling pixel stars
        for (sx, sy, phase) in stars {
            let bright = ((f + phase) % 11) < 4
            if bright {
                let x = sx * CGFloat(W), y = sy * CGFloat(H)
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 0.92, alpha: 0.85))
                ctx.fill(CGRect(x: x - 6, y: y - 1.5, width: 12, height: 3))
                ctx.fill(CGRect(x: x - 1.5, y: y - 6, width: 3, height: 12))
            }
        }
        // Subtle neon-green NVG lens pulse on Storm Six (left cliff)
        let pulse = CGFloat(0.16 + 0.14 * sin(Double(f) / 11.0 * 2.0 * .pi))
        ctx.setFillColor(CGColor(red: 0.2, green: 1.0, blue: 0.3, alpha: pulse))
        ctx.fillEllipse(in: CGRect(x: 0.172 * CGFloat(W), y: 0.598 * CGFloat(H), width: 22, height: 22))

        // Classic rolling pixel tumbleweed crossing the open canyon floor
        let t = CGFloat(f) / 10.0
        let tx = CGFloat(W) * (0.70 - t * 0.42)
        let bounce = abs(sin(t * .pi * 3.0)) * 22.0
        let ty = CGFloat(H) * 0.21 + bounce
        ctx.saveGState()
        ctx.translateBy(x: tx, y: ty)
        ctx.rotate(by: t * .pi * 4.0)
        // Soft shadow on canyon floor
        ctx.setFillColor(CGColor(red: 0.12, green: 0.04, blue: 0.02, alpha: 0.35))
        ctx.fillEllipse(in: CGRect(x: -28, y: -32 - bounce, width: 56, height: 14))
        // Tumbleweed twigs
        ctx.setStrokeColor(CGColor(red: 0.42, green: 0.24, blue: 0.10, alpha: 0.92))
        ctx.setLineWidth(5)
        ctx.strokeEllipse(in: CGRect(x: -24, y: -24, width: 48, height: 48))
        ctx.setStrokeColor(CGColor(red: 0.58, green: 0.36, blue: 0.16, alpha: 0.9))
        ctx.setLineWidth(3.5)
        for a in stride(from: 0.0, to: 3.14, by: 0.62) {
            ctx.move(to: CGPoint(x: cos(a) * 22, y: sin(a) * 22))
            ctx.addLine(to: CGPoint(x: -cos(a) * 22, y: -sin(a) * 22))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }
    savePNG(frame, to: "\(root)/resources/imgs/menu/mm\(i).png")
}
print("wrote mm1..mm11")

// 3. Loading Screen ls1..ls21 (3 crisp firing-range shots with muzzle flash, tracer, target sparks & blinking RANGE OPEN light)
let lsCG = loadCG(lsSrc)
let barrelX = CGFloat(W) * 0.438
let barrelY = CGFloat(H) * 0.432
let targetX = CGFloat(W) * 0.935
let targetY = CGFloat(H) * 0.472
let rangeLightX = CGFloat(W) * 0.644
let rangeLightY = CGFloat(H) * 0.818

for i in 1...21 {
    let f = i - 1
    let cycle = f % 7 // 3 shots across 21 frames (7 frames per shot)
    let shotsHit = f / 7 + (cycle >= 4 ? 1 : 0)
    let frame = makeCanvas(width: W, height: H, base: lsCG) { ctx in
        // Composite exact original scanline "LOADING..." directly onto the clean weathered concrete wall (zero seam!)
        ctx.interpolationQuality = .none
        ctx.draw(origLoadingTextCG, in: CGRect(x: CGFloat(W) * 0.042, y: CGFloat(H) * 0.755, width: CGFloat(W) * 0.305, height: CGFloat(H) * 0.145))

        // Blinking RANGE OPEN red beacon halo
        if (f / 3) % 2 == 0 {
            ctx.setFillColor(CGColor(red: 1.0, green: 0.15, blue: 0.1, alpha: 0.35))
            ctx.fillEllipse(in: CGRect(x: rangeLightX - 42, y: rangeLightY - 42, width: 84, height: 84))
        }

        // Accumulated bullet holes on the paper target
        let holes: [(CGFloat, CGFloat)] = [(-8, 12), (10, -14), (-4, -2)]
        for h in 0..<min(shotsHit, holes.count) {
            let hx = targetX + holes[h].0, hy = targetY + holes[h].1
            ctx.setFillColor(CGColor(red: 0.08, green: 0.05, blue: 0.05, alpha: 0.95))
            ctx.fillEllipse(in: CGRect(x: hx - 8, y: hy - 8, width: 16, height: 16))
        }

        // Muzzle flash on cycle == 1
        if cycle == 1 {
            ctx.setFillColor(CGColor(red: 1.0, green: 0.55, blue: 0.1, alpha: 0.9))
            ctx.fillEllipse(in: CGRect(x: barrelX - 8, y: barrelY - 28, width: 72, height: 56))
            ctx.setFillColor(CGColor(red: 1.0, green: 0.96, blue: 0.6, alpha: 0.98))
            ctx.fillEllipse(in: CGRect(x: barrelX, y: barrelY - 14, width: 42, height: 28))
        }
        // Flying glowing tracer bolt on cycle == 1, 2, 3
        if cycle >= 1 && cycle <= 3 {
            let prog = CGFloat(cycle) / 3.4
            let bx = barrelX + (targetX - barrelX) * prog
            ctx.setFillColor(CGColor(red: 1.0, green: 0.6, blue: 0.1, alpha: 0.7))
            ctx.fill(CGRect(x: bx - 44, y: barrelY - 9, width: 78, height: 18))
            ctx.setFillColor(CGColor(red: 1.0, green: 0.98, blue: 0.75, alpha: 1.0))
            ctx.fill(CGRect(x: bx - 18, y: barrelY - 4, width: 46, height: 8))
        }
        // Target impact sparks on cycle == 4, 5
        if cycle == 4 || cycle == 5 {
            let r: CGFloat = (cycle == 4) ? 38 : 22
            ctx.setFillColor(CGColor(red: 1.0, green: 0.5, blue: 0.1, alpha: 0.85))
            ctx.fillEllipse(in: CGRect(x: targetX - r, y: targetY - r, width: r * 2, height: r * 2))
            ctx.setFillColor(CGColor(red: 1.0, green: 0.95, blue: 0.6, alpha: 0.95))
            ctx.fillEllipse(in: CGRect(x: targetX - r * 0.5, y: targetY - r * 0.5, width: r, height: r))
        }
    }
    savePNG(frame, to: "\(root)/resources/imgs/loadingScreen/ls\(i).png")
}
print("wrote ls1..ls21")
