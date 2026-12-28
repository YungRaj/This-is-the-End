//
//  RetroScanlineFont.swift
//  This is the End
//

import UIKit

/// Renders any string using the game's **exact original alphabet glyph textures** (`resources/imgs/font/font_<X>.png`)
/// extracted directly from `title.png` ("THIS IS THE END"), `play.png`, `back.png`, `powerups.png`,
/// `badges.png`, `stormSix_fire.png`, `stormSix_jump.png`, `quit.png`, `save.png`, and `0w..9w.png`.
enum RetroScanlineFont {
    /// Classic arcade neon green used on `THIS IS THE END`, `PLAY`, `HELP`, `BACK`, and `SETTINGS`.
    static let neonGreen = UIColor(red: 0.0, green: 1.0, blue: 0.0, alpha: 1.0)

    private static var glyphCache: [String: CGImage] = [:]

    private static func assetKey(for ch: Character) -> String? {
        switch ch {
        case "A"..."Z", "0"..."9": return String(ch)
        case "-": return "dash"
        case "+": return "plus"
        case "&": return "amp"
        case "/": return "slash"
        case "!": return "excl"
        case "?": return "quest"
        case ".": return "dot"
        case ":": return "colon"
        default: return nil
        }
    }

    private static func glyphImage(for ch: Character) -> CGImage? {
        guard let key = assetKey(for: ch) else { return nil }
        if let cached = glyphCache[key] { return cached }
        guard let img = UIImage(named: "font_\(key).png")?.cgImage else { return nil }
        glyphCache[key] = img
        return img
    }

    /// Renders `text` (uppercased) by compositing the exact original alphabet glyph textures,
    /// tinted to full-opacity `color`.
    static func render(
        _ text: String,
        height: CGFloat,
        color: UIColor = neonGreen,
        scanlines: Int = 11
    ) -> UIImage {
        let upper = text.uppercased()
        let letterGap = height * 0.14
        let spaceWidth = height * 0.48

        // Measure total width from actual glyph aspect ratios.
        var items: [(cg: CGImage?, drawW: CGFloat)] = []
        var totalW: CGFloat = 0
        var prevWasGlyph = false
        for ch in upper {
            if ch == " " {
                items.append((nil, spaceWidth))
                totalW += spaceWidth
                prevWasGlyph = false
                continue
            }
            guard let cg = glyphImage(for: ch) else { continue }
            if prevWasGlyph { totalW += letterGap }
            let drawW = CGFloat(cg.width) * (height / CGFloat(max(1, cg.height)))
            items.append((cg, drawW))
            totalW += drawW
            prevWasGlyph = true
        }

        let outW = max(1, ceil(totalW))
        let outH = max(1, ceil(height))

        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = UIScreen.main.scale

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: outW, height: outH), format: format)
        return renderer.image { ctx in
            let cgCtx = ctx.cgContext
            // Flip once so CGContext.clip(to:mask:) draws right-side-up in UIKit coordinates.
            cgCtx.translateBy(x: 0, y: outH)
            cgCtx.scaleBy(x: 1, y: -1)

            var rF: CGFloat = 0, gF: CGFloat = 1, bF: CGFloat = 0, aF: CGFloat = 1
            color.getRed(&rF, green: &gF, blue: &bF, alpha: &aF)
            let fillColor = CGColor(red: rF, green: gF, blue: bF, alpha: 1.0)

            var cursorX: CGFloat = 0
            var drewPrev = false
            for item in items {
                guard let maskCG = item.cg else {
                    cursorX += item.drawW
                    drewPrev = false
                    continue
                }
                if drewPrev { cursorX += letterGap }
                let rect = CGRect(x: cursorX, y: 0, width: item.drawW, height: outH)
                cgCtx.saveGState()
                cgCtx.clip(to: rect, mask: maskCG)
                cgCtx.setFillColor(fillColor)
                cgCtx.fill(rect)
                cgCtx.restoreGState()
                cursorX += item.drawW
                drewPrev = true
            }
        }
    }

    /// Convenience factory returning a properly sized, aspect-fit `UIImageView` of the scanline text.
    static func imageView(
        _ text: String,
        height: CGFloat,
        color: UIColor = neonGreen,
        scanlines: Int = 11
    ) -> UIImageView {
        let img = render(text, height: height, color: color, scanlines: scanlines)
        let iv = UIImageView(image: img)
        iv.contentMode = .scaleAspectFit
        iv.bounds = CGRect(origin: .zero, size: img.size)
        return iv
    }
}
