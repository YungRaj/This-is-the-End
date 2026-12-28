//
//  HelpMenuVC.swift
//  This is the End
//

import AccessibilityID
import UIKit

/// Help screen view controller presenting a retro arcade Field Manual styled with the game's
/// original neon-green scanline font, striped border chrome, interactive section tabs, and
/// live 16-bit sprites for controls, power-ups, hazards, and Villain V.
class HelpMenuVC: UIViewController {
    private enum Section: Int, CaseIterable {
        case controls = 0
        case powerUps = 1
        case hazards = 2

        var title: String {
            switch self {
            case .controls: return "CONTROLS"
            case .powerUps: return "POWER-UPS"
            case .hazards: return "HAZARDS & BOSS"
            }
        }
    }

    private struct ManualEntry {
        let iconName: String
        let iconRotation: CGFloat
        let title: String
        let subtitle: String
        let accent: UIColor
    }

    private var backButton = UIButton(type: .custom)
    private var tabButtons: [UIButton] = []
    private var contentPanel = UIView()
    private var activeSection: Section = .controls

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

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpView()
    }

    private func setUpView() {
        // Classic retro dark steel-gray backdrop matching GameStateMenuVC & retro buttons.
        view.backgroundColor = UIColor(red: 0.14, green: 0.15, blue: 0.17, alpha: 1.0)

        let buttonImg = UIImage(named: "button.png")
        let backImg = UIImage(named: "back.png")?.cgImage
        let borderImg = Bundle.main.path(forResource: "heightborder", ofType: "png")
            .flatMap { UIImage(contentsOfFile: $0)?.cgImage }

        for line in [line1, line2, line3, line4] {
            line.anchorPoint = .zero
            line.contents = borderImg
        }

        let screen = UIScreen.main.bounds
        let size = screen.size
        var frame = CGRect(x: 0, y: 0, width: screen.width, height: screen.height / (screen.width / (55.0 / 2.0)))

        line1.frame = frame
        frame.origin = CGPoint(x: screen.width, y: 0)
        line2.frame = frame
        line2.transform = CATransform3DMakeRotation(.pi / 2, 0, 0, 1)

        frame.origin = CGPoint(x: screen.width, y: screen.height)
        line3.frame = frame
        line3.transform = CATransform3DMakeRotation(.pi, 0, 0, 1)

        frame.origin = CGPoint(x: 0, y: screen.height)
        line4.frame = frame
        line4.transform = CATransform3DMakeRotation(-.pi / 2, 0, 0, 1)

        view.layer.addSublayer(line2)
        view.layer.addSublayer(line4)
        view.layer.addSublayer(line1)
        view.layer.addSublayer(line3)

        // Retro Back button (top-left)
        backButton.frame = CGRect(x: size.width * 0.055, y: size.height * 0.065, width: size.width * 0.125, height: size.height * 0.115)
        backButton.setBackgroundImage(buttonImg, for: .normal)
        backButton.accessibilityIdentifier = AccessibilityID.HelpMenu.backButton
        view.addSubview(backButton)

        let btnSize = backButton.frame.size
        let backText = CALayer()
        backText.frame = CGRect(x: btnSize.width / 6, y: btnSize.height / 4, width: btnSize.width / 1.5, height: btnSize.height / 2)
        backText.contents = backImg
        backButton.layer.addSublayer(backText)

        // Original neon-green scanline header: "FIELD MANUAL"
        let headerH = max(24, size.height * 0.082)
        let headerView = RetroScanlineFont.imageView("FIELD MANUAL", height: headerH, color: RetroScanlineFont.neonGreen)
        headerView.frame = CGRect(
            x: size.width * 0.22,
            y: size.height * 0.068,
            width: size.width * 0.56,
            height: headerH * 1.15
        )
        view.addSubview(headerView)

        // 3 Retro Tab Buttons (CONTROLS | POWER-UPS | HAZARDS & BOSS)
        let tabY = size.height * 0.195
        let tabH = size.height * 0.105
        let totalTabW = size.width * 0.84
        let tabGap = size.width * 0.02
        let tabW = (totalTabW - tabGap * 2) / 3.0
        let tabStartX = (size.width - totalTabW) * 0.5

        tabButtons = []
        for (idx, section) in Section.allCases.enumerated() {
            let btn = UIButton(type: .custom)
            btn.tag = idx
            btn.accessibilityIdentifier = AccessibilityID.HelpMenu.tab(idx)
            btn.accessibilityLabel = section.title
            btn.frame = CGRect(x: tabStartX + CGFloat(idx) * (tabW + tabGap), y: tabY, width: tabW, height: tabH)
            btn.setBackgroundImage(buttonImg, for: .normal)
            btn.layer.cornerRadius = 2
            btn.layer.masksToBounds = false

            let lblImg = RetroScanlineFont.render(section.title, height: max(12, tabH * 0.44), color: RetroScanlineFont.neonGreen, scanlines: 9)
            let lblView = UIImageView(image: lblImg)
            lblView.contentMode = .scaleAspectFit
            lblView.frame = CGRect(x: tabW * 0.08, y: tabH * 0.24, width: tabW * 0.84, height: tabH * 0.52)
            lblView.isUserInteractionEnabled = false
            btn.addSubview(lblView)

            view.addSubview(btn)
            tabButtons.append(btn)
        }

        // Main retro arcade content panel
        contentPanel.frame = CGRect(
            x: size.width * 0.08,
            y: size.height * 0.325,
            width: size.width * 0.84,
            height: size.height * 0.595
        )
        contentPanel.backgroundColor = UIColor(red: 0.20, green: 0.22, blue: 0.25, alpha: 0.96)
        contentPanel.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
        contentPanel.layer.borderWidth = 2.5
        contentPanel.accessibilityIdentifier = AccessibilityID.HelpMenu.contentPanel
        view.addSubview(contentPanel)

        selectSection(.controls)
    }

    private func selectSection(_ section: Section) {
        activeSection = section
        for (idx, btn) in tabButtons.enumerated() {
            let selected = (idx == section.rawValue)
            btn.isSelected = selected
            btn.alpha = 1.0
            btn.layer.borderWidth = selected ? 2.5 : 0.0
            btn.layer.borderColor = RetroScanlineFont.neonGreen.cgColor
            if let lbl = btn.subviews.first(where: { $0 is UIImageView }) as? UIImageView {
                lbl.image = RetroScanlineFont.render(
                    Section.allCases[idx].title,
                    height: max(12, btn.bounds.height * 0.44),
                    color: selected ? .white : RetroScanlineFont.neonGreen,
                    scanlines: 9
                )
            }
        }
        renderSectionContent(section)
    }

    private func renderSectionContent(_ section: Section) {
        contentPanel.subviews.forEach { $0.removeFromSuperview() }
        let pw = contentPanel.bounds.width
        let ph = contentPanel.bounds.height

        switch section {
        case .controls:
            renderControlsPage(width: pw, height: ph)
        case .powerUps:
            let entries: [ManualEntry] = [
                ManualEntry(iconName: "mysteryblock.png", iconRotation: 0, title: "MYSTERY BOX", subtitle: "Headbutt from below to pop out random gear", accent: .yellow),
                ManualEntry(iconName: "Attack1.png", iconRotation: 0, title: "PLASMA RIFLE", subtitle: "Upgrades Storm Six to 2x damage rapid fire", accent: .cyan),
                ManualEntry(iconName: "Defense1.png", iconRotation: 0, title: "ENERGY SHIELD", subtitle: "Absorbs 2 incoming enemy or hazard hits", accent: .cyan),
                ManualEntry(iconName: "Health1.png", iconRotation: 0, title: "MEDKIT +35 HP", subtitle: "Restores health immediately in combat", accent: RetroScanlineFont.neonGreen),
                ManualEntry(iconName: "Jump1.png", iconRotation: 0, title: "HYPER JUMP", subtitle: "15s super leap boost for high routes", accent: .orange),
                ManualEntry(iconName: "Run1.png", iconRotation: 0, title: "TURBO SPEED", subtitle: "15s sprint speed boost across stages", accent: .yellow),
            ]
            renderCardGrid(entries: entries, width: pw, height: ph)
        case .hazards:
            let entries: [ManualEntry] = [
                ManualEntry(iconName: "jump_pad.png", iconRotation: 0, title: "JUMP PAD", subtitle: "Launches you to high bonus rooftop paths", accent: RetroScanlineFont.neonGreen),
                ManualEntry(iconName: "checkpoint_on.png", iconRotation: 0, title: "CHECKPOINT", subtitle: "Locks mid-stage respawn when activated", accent: RetroScanlineFont.neonGreen),
                ManualEntry(iconName: "hazard_spike.png", iconRotation: 0, title: "LASER SPIKES", subtitle: "25 HP damage — leap cleanly over them", accent: .red),
                ManualEntry(iconName: "moving_platform.png", iconRotation: 0, title: "HOVER FERRY", subtitle: "Time your jump onto moving sky platforms", accent: .cyan),
                ManualEntry(iconName: "woodblock.png", iconRotation: 0, title: "WOOD CRATES", subtitle: "Blast with your SMG to shatter & score +25", accent: .orange),
                ManualEntry(iconName: "v_stand.png", iconRotation: 0, title: "VILLAIN V", subtitle: "Level 3 Boss — new attacks every world!", accent: .red),
            ]
            renderCardGrid(entries: entries, width: pw, height: ph)
        }
    }

    private func renderControlsPage(width pw: CGFloat, height ph: CGFloat) {
        // Left showcase: Storm Six standing sprite + scanline nameplate
        let heroBoxW = pw * 0.28
        let heroCard = UIView(frame: CGRect(x: pw * 0.025, y: ph * 0.06, width: heroBoxW, height: ph * 0.88))
        heroCard.backgroundColor = UIColor(red: 0.13, green: 0.15, blue: 0.18, alpha: 1.0)
        heroCard.layer.borderColor = UIColor(red: 0.0, green: 0.75, blue: 0.0, alpha: 0.7).cgColor
        heroCard.layer.borderWidth = 1.5
        contentPanel.addSubview(heroCard)

        let heroSprite = UIImageView(image: UIImage(named: "stormSix_standing_1.png"))
        heroSprite.contentMode = .scaleAspectFit
        heroSprite.layer.magnificationFilter = .nearest
        heroSprite.frame = CGRect(x: heroBoxW * 0.10, y: heroCard.bounds.height * 0.08, width: heroBoxW * 0.80, height: heroCard.bounds.height * 0.66)
        heroCard.addSubview(heroSprite)

        let heroTitle = RetroScanlineFont.imageView("STORM SIX", height: max(12, ph * 0.085), color: RetroScanlineFont.neonGreen, scanlines: 9)
        heroTitle.frame = CGRect(x: heroBoxW * 0.08, y: heroCard.bounds.height * 0.77, width: heroBoxW * 0.84, height: heroCard.bounds.height * 0.16)
        heroCard.addSubview(heroTitle)

        // Right column: 3 crisp control rows with real button art + scanline headings
        let rows: [ManualEntry] = [
            ManualEntry(iconName: "arrow.png", iconRotation: -.pi / 2, title: "LEFT / RIGHT", subtitle: "Run across rooftops and steer cleanly in mid-air", accent: RetroScanlineFont.neonGreen),
            ManualEntry(iconName: "stormSix_jump.png", iconRotation: 0, title: "JUMP & STOMP", subtitle: "Leap gaps, hit ? blocks, or stomp unspiked foes", accent: RetroScanlineFont.neonGreen),
            ManualEntry(iconName: "stormSix_fire.png", iconRotation: 0, title: "FIRE BLASTER", subtitle: "Rapid-fire SMG — chain kills for up to 5x COMBO", accent: RetroScanlineFont.neonGreen),
        ]

        let listX = heroBoxW + pw * 0.05
        let listW = pw - listX - pw * 0.025
        let rowGap = ph * 0.045
        let rowH = (ph * 0.88 - rowGap * 2) / 3.0

        for (i, entry) in rows.enumerated() {
            let y = ph * 0.06 + CGFloat(i) * (rowH + rowGap)
            let card = makeEntryCard(entry: entry, frame: CGRect(x: listX, y: y, width: listW, height: rowH), isWideRow: true)
            contentPanel.addSubview(card)
        }
    }

    private func renderCardGrid(entries: [ManualEntry], width pw: CGFloat, height ph: CGFloat) {
        let cols = 2
        let rows = 3
        let padX = pw * 0.025
        let padY = ph * 0.055
        let gapX = pw * 0.022
        let gapY = ph * 0.04
        let cardW = (pw - padX * 2 - gapX * CGFloat(cols - 1)) / CGFloat(cols)
        let cardH = (ph - padY * 2 - gapY * CGFloat(rows - 1)) / CGFloat(rows)

        for (idx, entry) in entries.enumerated() {
            let c = idx % cols
            let r = idx / cols
            let x = padX + CGFloat(c) * (cardW + gapX)
            let y = padY + CGFloat(r) * (cardH + gapY)
            let card = makeEntryCard(entry: entry, frame: CGRect(x: x, y: y, width: cardW, height: cardH), isWideRow: false)
            contentPanel.addSubview(card)
        }
    }

    private func makeEntryCard(entry: ManualEntry, frame: CGRect, isWideRow: Bool) -> UIView {
        let card = UIView(frame: frame)
        card.backgroundColor = UIColor(red: 0.13, green: 0.15, blue: 0.18, alpha: 1.0)
        card.layer.borderColor = UIColor(red: 0.0, green: 0.75, blue: 0.0, alpha: 0.65).cgColor
        card.layer.borderWidth = 1.5

        let w = frame.width, h = frame.height
        let iconBoxSize = min(h * 0.78, isWideRow ? w * 0.18 : w * 0.24)
        let iconView = UIImageView(image: UIImage(named: entry.iconName))
        iconView.contentMode = .scaleAspectFit
        iconView.layer.magnificationFilter = .nearest
        iconView.frame = CGRect(x: h * 0.14, y: (h - iconBoxSize) * 0.5, width: iconBoxSize, height: iconBoxSize)
        if entry.iconRotation != 0 {
            iconView.transform = CGAffineTransform(rotationAngle: entry.iconRotation)
        }
        card.addSubview(iconView)

        let textX = iconView.frame.maxX + h * 0.16
        let textW = w - textX - h * 0.14

        // Title in the exact original slanted scanline font!
        let titleH = max(11, h * (isWideRow ? 0.30 : 0.31))
        let titleImg = RetroScanlineFont.render(entry.title, height: titleH, color: entry.accent, scanlines: 9)
        let titleView = UIImageView(image: titleImg)
        titleView.contentMode = .left
        // Fit nicely inside available width if a long heading would overflow
        let drawW = min(textW, titleImg.size.width)
        let scale = titleImg.size.width > textW ? (textW / titleImg.size.width) : 1.0
        let drawH = titleImg.size.height * scale
        titleView.contentMode = .scaleAspectFit
        titleView.frame = CGRect(x: textX, y: h * 0.12, width: drawW, height: max(10, drawH))
        card.addSubview(titleView)

        // Crisp readable retro subtitle
        let sub = UILabel(frame: CGRect(x: textX, y: h * 0.48, width: textW, height: h * 0.44))
        sub.text = entry.subtitle
        sub.font = UIFont(name: "Courier-Bold", size: max(10, h * (isWideRow ? 0.20 : 0.185)))
        sub.textColor = UIColor(white: 0.92, alpha: 1.0)
        sub.numberOfLines = 2
        sub.adjustsFontSizeToFitWidth = true
        sub.minimumScaleFactor = 0.72
        card.addSubview(sub)

        return card
    }

    private func mainMenuViewController() -> MainMenuViewController? {
        parent?.children.first { $0 is MainMenuViewController } as? MainMenuViewController
    }

    private func setUpTapGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(tapView(_:)))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        tapGesture = gesture
    }

    /// Handles Back navigation and section tab switching.
    @objc private func tapView(_ recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: view)
        if backButton.frame.contains(point), let parentVC = parent {
            SoundEngine.shared.play(.coin)
            let transition = CATransition()
            transition.duration = 0.5
            transition.type = .push
            transition.subtype = .fromBottom

            let mainMenuVC = mainMenuViewController()
            view.removeFromSuperview()
            removeFromParent()

            if let mainMenuView = mainMenuVC?.view {
                parentVC.view.addSubview(mainMenuView)
            }
            parentVC.view.layer.add(transition, forKey: nil)
            return
        }

        for (idx, btn) in tabButtons.enumerated() where btn.frame.contains(point) {
            if let section = Section(rawValue: idx), section != activeSection {
                SoundEngine.shared.play(.coin)
                selectSection(section)
            }
            return
        }
    }
}
