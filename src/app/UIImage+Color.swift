//
//  UIImage+Color.swift
//  This is the End
//

import UIKit

extension UIImage {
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
