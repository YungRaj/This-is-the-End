//
//  StoreViewController.swift
//  This is the End
//

import AccessibilityID
import StoreKit
import UIKit

/// Modal slide-in Store overlay displaying a scrollable 3-column catalog of Coins, ``PowerUpType`` items, and ``BadgeType`` items.
class StoreViewController: UIViewController {
    private var storeContents: UIScrollView?
    private var backButton = UIButton(type: .custom)
    private var tapGesture: UITapGestureRecognizer?
    private var line1 = CALayer()
    private var line2 = CALayer()
    private var line3 = CALayer()
    private var line4 = CALayer()

    init() {
        super.init(nibName: nil, bundle: nil)
        setUpTapGesture()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override func loadView() {
        let screen = UIScreen.main.bounds
        view = UIView(frame: CGRect(
            x: screen.width / 8,
            y: screen.height / 8,
            width: screen.width * 3 / 4,
            height: screen.height * 3 / 4
        ))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpView()
    }

    private func setUpView() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            setUpPadView()
        } else {
            setUpPhoneView()
        }
    }

    private func setUpPadView() {
        setUpPhoneView()
    }

    /// Builds the striped border, Store banner, Back button, and 3-column `UIScrollView` item grid.
    private func setUpPhoneView() {
        view.backgroundColor = UIColor(white: 0.7, alpha: 1.0)
        let storeImg = Bundle.main.path(forResource: "store", ofType: "png").flatMap { UIImage(contentsOfFile: $0) }
        let buttonImg = UIImage(named: "button.png")
        let backImg = UIImage(named: "back.png")?.cgImage
        let borderImg = Bundle.main.path(forResource: "heightborder", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        for line in [line1, line2, line3, line4] {
            line.anchorPoint = .zero
            line.contents = borderImg
        }

        let screen = view.frame
        let size = screen.size
        let thickness = screen.height / (screen.width / (55.0 / 2.0))

        line1.frame = CGRect(x: 0, y: 0, width: screen.width, height: thickness)
        line2.frame = CGRect(x: screen.width, y: 0, width: screen.height, height: thickness)
        line2.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)
        line3.frame = CGRect(x: screen.width, y: screen.height, width: screen.width, height: thickness)
        line3.transform = CATransform3DMakeRotation(.pi, 0, 0, 1)
        line4.frame = CGRect(x: 0, y: screen.height, width: screen.height, height: thickness)
        line4.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

        view.layer.addSublayer(line2)
        view.layer.addSublayer(line4)
        view.layer.addSublayer(line1)
        view.layer.addSublayer(line3)

        let blackBackground = CALayer()
        blackBackground.frame = CGRect(x: size.width / 2.9, y: size.height / 20, width: size.width / 3.25, height: size.height / 5)
        blackBackground.backgroundColor = UIColor.black.cgColor
        blackBackground.borderColor = UIColor.green.cgColor
        blackBackground.borderWidth = blackBackground.frame.height / 15

        let storeText = CALayer()
        storeText.contents = storeImg?.cgImage
        storeText.frame = CGRect(x: size.width / 2.65, y: size.height / 12, width: size.width / 4, height: size.height / 8)

        view.layer.addSublayer(blackBackground)
        view.layer.addSublayer(storeText)

        backButton.frame = CGRect(x: size.width / 20, y: size.height / 16, width: size.width / 7, height: size.height / 7)
        backButton.setBackgroundImage(buttonImg, for: .normal)
        backButton.accessibilityIdentifier = AccessibilityID.Store.backButton
        view.addSubview(backButton)

        let btnSize = backButton.frame.size
        let backText = CALayer()
        backText.frame = CGRect(x: btnSize.width / 6, y: btnSize.height / 4, width: btnSize.width / 1.5, height: btnSize.height / 2)
        backText.contents = backImg
        backButton.layer.addSublayer(backText)

        let scroll = UIScrollView(frame: CGRect(
            x: view.frame.width / 36,
            y: view.frame.height / 4,
            width: view.frame.width * 17 / 18,
            height: view.frame.height * 7 / 10
        ))
        let itemSize = CGSize(width: view.frame.width / 3.182225, height: view.frame.height / 4)
        let badgeCases = BadgeType.allCases
        let powerUpCases = PowerUpType.allCases

        scroll.backgroundColor = .gray
        scroll.contentSize = CGSize(width: itemSize.width, height: itemSize.height * (CGFloat(badgeCases.count) + 0.5))
        scroll.showsVerticalScrollIndicator = true
        scroll.isScrollEnabled = true
        scroll.isUserInteractionEnabled = true
        scroll.accessibilityIdentifier = AccessibilityID.Store.scrollView
        view.addSubview(scroll)
        storeContents = scroll

        var y: CGFloat = 0
        for i in 0...badgeCases.count {
            var cellFrame = CGRect(x: 0, y: y, width: itemSize.width, height: i == 0 ? itemSize.height / 2 : itemSize.height)
            let cellLeft = UIView(frame: cellFrame)
            cellFrame.origin.x += itemSize.width
            let cellMiddle = UIView(frame: cellFrame)
            cellFrame.origin.x += itemSize.width
            let cellRight = UIView(frame: cellFrame)

            for cell in [cellLeft, cellMiddle, cellRight] {
                cell.layer.borderColor = UIColor.black.cgColor
                cell.layer.borderWidth = itemSize.height / 15
            }

            if i == 0 {
                let coinsLayer = CALayer()
                coinsLayer.contents = Bundle.main.path(forResource: "coins", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
                coinsLayer.frame = CGRect(x: cellFrame.width / 3, y: cellFrame.height / 4, width: cellFrame.width / 3, height: cellFrame.height / 2)
                cellLeft.layer.addSublayer(coinsLayer)

                let powerUpsLayer = CALayer()
                powerUpsLayer.contents = Bundle.main.path(forResource: "powerups", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
                powerUpsLayer.frame = CGRect(x: cellFrame.width / 4, y: cellFrame.height / 4, width: cellFrame.width / 2, height: cellFrame.height / 2)
                cellMiddle.layer.addSublayer(powerUpsLayer)

                let badgesLayer = CALayer()
                badgesLayer.contents = Bundle.main.path(forResource: "badges", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
                badgesLayer.frame = CGRect(x: cellFrame.width / 4, y: cellFrame.height / 4, width: cellFrame.width / 2, height: cellFrame.height / 2)
                cellRight.layer.addSublayer(badgesLayer)
            } else {
                let idx = i - 1
                if idx < powerUpCases.count {
                    let powerUpName = powerUpCases[idx].assetName
                    let imgLayer = CALayer()
                    imgLayer.contents = Bundle.main.path(forResource: "\(powerUpName)1", ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
                    imgLayer.frame = CGRect(x: itemSize.width / 6, y: itemSize.height / 8, width: itemSize.width / 6, height: itemSize.width / 6)
                    cellMiddle.layer.addSublayer(imgLayer)

                    let label = UILabel()
                    let textSize = itemSize.height / 7
                    label.text = powerUpName
                    label.font = .systemFont(ofSize: textSize)
                    let textWidth = textSize * CGFloat(powerUpName.count)
                    label.frame = CGRect(x: itemSize.width / 4 - textWidth / 2, y: itemSize.height / 1.75, width: textWidth, height: textSize * 1.2)
                    label.adjustsFontSizeToFitWidth = true
                    label.textAlignment = .center
                    cellMiddle.addSubview(label)
                }

                if idx < badgeCases.count {
                    let badgeName = badgeCases[idx].assetName
                    let imgLayer = CALayer()
                    imgLayer.contents = Bundle.main.path(forResource: badgeName, ofType: "png").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
                    imgLayer.frame = CGRect(x: itemSize.width / 6, y: itemSize.height / 8, width: itemSize.width / 6, height: itemSize.width / 6)
                    cellRight.layer.addSublayer(imgLayer)

                    let label = UILabel()
                    let textSize = itemSize.height / 8
                    label.text = badgeName
                    label.font = .systemFont(ofSize: textSize)
                    let textWidth = textSize * CGFloat(badgeName.count)
                    label.frame = CGRect(x: itemSize.width / 4 - textWidth / 2, y: itemSize.height / 1.75, width: textWidth, height: textSize * 1.2)
                    label.adjustsFontSizeToFitWidth = true
                    label.textAlignment = .center
                    cellRight.addSubview(label)
                }
            }

            scroll.addSubview(cellLeft)
            if i - 1 < powerUpCases.count {
                scroll.addSubview(cellMiddle)
            }
            if i - 1 < badgeCases.count {
                scroll.addSubview(cellRight)
            }
            y += cellFrame.height
        }
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    /// Animates the Store overlay off-screen when Back is tapped and re-enables interaction on ``GameStateMenuVC``.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)
        if backButton.frame.contains(point) {
            let oldFrame = view.frame
            let newFrame = CGRect(x: oldFrame.origin.x, y: -oldFrame.height, width: oldFrame.width, height: oldFrame.height)
            UIView.animate(withDuration: 0.8, animations: {
                self.view.frame = newFrame
            }) { finished in
                if finished {
                    self.view.removeFromSuperview()
                    for controller in self.parent?.children ?? [] {
                        if controller is GameStateMenuVC {
                            controller.view.isUserInteractionEnabled = true
                        }
                    }
                    self.removeFromParent()
                }
            }
        }
    }
}
