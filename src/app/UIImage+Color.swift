//
//  UIImage+Color.swift
//  This is the End
//

import UIKit

/// Convenience tinting helpers for `UIImage`.
extension UIImage {
    /// Loads an image by name and applies a color-burn tint masked to the image's alpha channel.
    /// - Parameters:
    ///   - name: The asset or bundle image filename.
    ///   - color: The fill color to blend onto the image.
    /// - Returns: A new tinted `UIImage`, or `nil` if the source image cannot be loaded.
    static func image(named name: String, withColor color: UIColor) -> UIImage? {
        guard let img = UIImage(named: name), let cgImage = img.cgImage else {
            return nil
        }

        UIGraphicsBeginImageContext(img.size)
        defer { UIGraphicsEndImageContext() }

        guard let context = UIGraphicsGetCurrentContext() else {
            return nil
        }

        color.setFill()
        context.translateBy(x: 0, y: img.size.height)
        context.scaleBy(x: 1.0, y: -1.0)
        context.setBlendMode(.colorBurn)

        let rect = CGRect(origin: .zero, size: img.size)
        context.draw(cgImage, in: rect)
        context.clip(to: rect, mask: cgImage)
        context.addRect(rect)
        context.drawPath(using: .fill)

        return UIGraphicsGetImageFromCurrentImageContext()
    }
}
