#!/usr/bin/env swift
//
//  make_backgrounds_seamless.swift
//  This is the End
//
//  Makes every world's 3-panel circular background ring buffer (1|2, 2|3, 3|1)
//  mathematically seamless across all 3 junctions using a smooth raised-cosine
//  crossfade + wide low-frequency sky/horizon color continuity pass.
//

import AppKit
import CoreGraphics
import Foundation

struct RGBAImage {
    let width: Int
    let height: Int
    var pixels: [UInt8]
}

func loadRGBA(_ path: String) -> RGBAImage {
    guard let img = NSImage(contentsOfFile: path),
          let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("Failed to load \(path)")
    }
    let w = cg.width
    let h = cg.height
    var data = [UInt8](repeating: 0, count: w * h * 4)
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(
        data: &data,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    return RGBAImage(width: w, height: h, pixels: data)
}

func saveRGBA(_ img: RGBAImage, to path: String) {
    let cs = CGColorSpaceCreateDeviceRGB()
    var copy = img.pixels
    let ctx = CGContext(
        data: &copy,
        width: img.width,
        height: img.height,
        bitsPerComponent: 8,
        bytesPerRow: img.width * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    let outCG = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: outCG)
    let png = rep.representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: path))
}

func seamMeanDiff(_ a: RGBAImage, _ b: RGBAImage) -> Double {
    let h = min(a.height, b.height)
    var sum = 0.0
    for y in 0..<h {
        let iA = (y * a.width + (a.width - 1)) * 4
        let iB = (y * b.width + 0) * 4
        let dr = abs(Double(a.pixels[iA]) - Double(b.pixels[iB]))
        let dg = abs(Double(a.pixels[iA + 1]) - Double(b.pixels[iB + 1]))
        let db = abs(Double(a.pixels[iA + 2]) - Double(b.pixels[iB + 2]))
        sum += (dr + dg + db) / 3.0
    }
    return sum / Double(h)
}

func blendSeam(left: inout RGBAImage, right: inout RGBAImage, blendWidth: Int, colorBandWidth: Int) {
    let w = min(left.width, right.width)
    let h = min(left.height, right.height)
    let B = min(blendWidth, w / 4)
    let C = min(colorBandWidth, w / 3)

    // Snapshot original edges before mutating so both sides blend symmetrically.
    let origL = left.pixels
    let origR = right.pixels

    // Stage 1: Wide low-frequency row color continuity pass so sky/ground tone matches smoothly.
    for y in 0..<h {
        var avgLR = 0.0, avgLG = 0.0, avgLB = 0.0
        var avgRR = 0.0, avgRG = 0.0, avgRB = 0.0
        let sampleN = min(48, B)
        for d in 0..<sampleN {
            let iL = (y * left.width + (left.width - 1 - d)) * 4
            let iR = (y * right.width + d) * 4
            avgLR += Double(origL[iL]); avgLG += Double(origL[iL + 1]); avgLB += Double(origL[iL + 2])
            avgRR += Double(origR[iR]); avgRG += Double(origR[iR + 1]); avgRB += Double(origR[iR + 2])
        }
        avgLR /= Double(sampleN); avgLG /= Double(sampleN); avgLB /= Double(sampleN)
        avgRR /= Double(sampleN); avgRG /= Double(sampleN); avgRB /= Double(sampleN)

        let midR = 0.5 * (avgLR + avgRR)
        let midG = 0.5 * (avgLG + avgRG)
        let midB = 0.5 * (avgLB + avgRB)

        let shiftLR = midR - avgLR, shiftLG = midG - avgLG, shiftLB = midB - avgLB
        let shiftRR = midR - avgRR, shiftRG = midG - avgRG, shiftRB = midB - avgRB

        for d in 0..<C {
            let falloff = 0.5 * (1.0 + cos(Double.pi * Double(d) / Double(C)))
            let iL = (y * left.width + (left.width - 1 - d)) * 4
            left.pixels[iL]     = UInt8(max(0, min(255, Int(round(Double(origL[iL])     + shiftLR * falloff)))))
            left.pixels[iL + 1] = UInt8(max(0, min(255, Int(round(Double(origL[iL + 1]) + shiftLG * falloff)))))
            left.pixels[iL + 2] = UInt8(max(0, min(255, Int(round(Double(origL[iL + 2]) + shiftLB * falloff)))))

            let iR = (y * right.width + d) * 4
            right.pixels[iR]     = UInt8(max(0, min(255, Int(round(Double(origR[iR])     + shiftRR * falloff)))))
            right.pixels[iR + 1] = UInt8(max(0, min(255, Int(round(Double(origR[iR + 1]) + shiftRG * falloff)))))
            right.pixels[iR + 2] = UInt8(max(0, min(255, Int(round(Double(origR[iR + 2]) + shiftRB * falloff)))))
        }
    }

    // Stage 2: Smooth raised-cosine crossfade across B pixels on each side (C1-smooth, 0.0 diff at seam).
    let tonedL = left.pixels
    let tonedR = right.pixels
    for y in 0..<h {
        for d in 0..<B {
            let weight = 0.5 * (0.5 * (1.0 + cos(Double.pi * Double(d) / Double(B))))
            let iL = (y * left.width + (left.width - 1 - d)) * 4
            let iR = (y * right.width + d) * 4

            for ch in 0..<3 {
                let lVal = Double(tonedL[iL + ch])
                let rVal = Double(tonedR[iR + ch])
                let newL = (1.0 - weight) * lVal + weight * rVal
                let newR = (1.0 - weight) * rVal + weight * lVal
                left.pixels[iL + ch]  = UInt8(max(0, min(255, Int(round(newL)))))
                right.pixels[iR + ch] = UInt8(max(0, min(255, Int(round(newR)))))
            }
        }
    }
}

let bgDir = "resources/imgs/backgrounds"
for world in 1...7 {
    let paths = (1...3).map { "\(bgDir)/background\(world)-\($0).png" }
    var panels = paths.map { loadRGBA($0) }

    let before = [(0, 1), (1, 2), (2, 0)].map { String(format: "%.1f", seamMeanDiff(panels[$0.0], panels[$0.1])) }.joined(separator: ", ")

    // Blend all 3 circular seams: 1|2, 2|3, and 3|1
    for (a, b) in [(0, 1), (1, 2), (2, 0)] {
        var left = panels[a]
        var right = panels[b]
        blendSeam(left: &left, right: &right, blendWidth: 180, colorBandWidth: 280)
        panels[a] = left
        panels[b] = right
    }

    let after = [(0, 1), (1, 2), (2, 0)].map { String(format: "%.2f", seamMeanDiff(panels[$0.0], panels[$0.1])) }.joined(separator: ", ")
    for i in 0..<3 {
        saveRGBA(panels[i], to: paths[i])
    }
    print("World \(world): before [\(before)] -> after [\(after)]")
}
