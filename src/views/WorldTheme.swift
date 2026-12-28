//
//  WorldTheme.swift
//  This is the End
//

import SpriteKit

/// Per-world visual palette and decor style used by ``LevelDecor`` and ``GameScene`` so props,
/// parallax silhouettes, and platform foundations always match the world's background art.
///
/// | World | Setting |
/// | :---: | :--- |
/// | 1 | Neon city at night |
/// | 2 | Frozen mountain peaks |
/// | 3 | Desert canyon |
/// | 4 | Overgrown forest military outpost |
/// | 5 | Volcanic Mars mining colony |
/// | 6 | Orbital space station |
/// | 7 | The Moon |
struct WorldTheme {
    /// How the parallax midground silhouettes are decorated.
    enum Skyline {
        /// Skyscrapers with lit pixel windows.
        case cityWindows
        /// Icy ridges with snow caps.
        case snowPeaks
        /// Sandstone mesas with sunlit rims.
        case mesaRims
        /// Stepped pixel pine treeline.
        case treeline
        /// Basalt spires with pulsing lava cracks.
        case volcanic
        /// Station modules with deck strips and blinking beacons.
        case station
        /// Gray regolith hills with craters.
        case craters
    }

    let skyline: Skyline
    /// Parallax silhouette fill color.
    let silhouette: SKColor
    /// Highlight color for silhouette trims (windows, rims, lava, deck strips).
    let accent: SKColor
    /// Scenic lamp pole color.
    let pole: SKColor
    /// Scenic lamp glow color.
    let glow: SKColor
    /// Background crate fill color.
    let crate: SKColor
    /// Background crate stripe color.
    let crateStripe: SKColor
    /// Foundation fill drawn beneath platform spans.
    let foundation: SKColor
    /// Girder color for foundation struts.
    let girder: SKColor

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> SKColor {
        SKColor(red: r, green: g, blue: b, alpha: a)
    }

    /// Returns the theme for world `world` (falls back to World 1 for unknown worlds).
    static func forWorld(_ world: Int) -> WorldTheme {
        switch world {
        case 2:
            return WorldTheme(
                skyline: .snowPeaks,
                silhouette: rgb(0.62, 0.74, 0.86, 0.55), accent: rgb(1.0, 1.0, 1.0, 0.85),
                pole: rgb(0.50, 0.58, 0.68, 0.85), glow: rgb(0.65, 0.92, 1.0),
                crate: rgb(0.42, 0.55, 0.68, 0.72), crateStripe: .white,
                foundation: rgb(0.25, 0.18, 0.14, 0.92), girder: rgb(0.36, 0.28, 0.22, 0.85)
            )
        case 3:
            return WorldTheme(
                skyline: .mesaRims,
                silhouette: rgb(0.55, 0.24, 0.12, 0.62), accent: rgb(0.98, 0.70, 0.32, 0.6),
                pole: rgb(0.42, 0.28, 0.18, 0.85), glow: .orange,
                crate: rgb(0.55, 0.38, 0.22, 0.72), crateStripe: .orange,
                foundation: rgb(0.40, 0.22, 0.12, 0.92), girder: rgb(0.52, 0.32, 0.17, 0.85)
            )
        case 4:
            return WorldTheme(
                skyline: .treeline,
                silhouette: rgb(0.10, 0.24, 0.12, 0.72), accent: rgb(0.45, 0.80, 0.35, 0.5),
                pole: rgb(0.35, 0.25, 0.15, 0.85), glow: rgb(1.0, 0.85, 0.40),
                crate: rgb(0.30, 0.33, 0.18, 0.72), crateStripe: .yellow,
                foundation: rgb(0.22, 0.16, 0.10, 0.92), girder: rgb(0.30, 0.24, 0.15, 0.85)
            )
        case 5:
            return WorldTheme(
                skyline: .volcanic,
                silhouette: rgb(0.30, 0.08, 0.06, 0.78), accent: rgb(1.0, 0.38, 0.10, 0.65),
                pole: rgb(0.36, 0.30, 0.30, 0.85), glow: rgb(1.0, 0.45, 0.15),
                crate: rgb(0.40, 0.20, 0.15, 0.72), crateStripe: .orange,
                foundation: rgb(0.25, 0.08, 0.06, 0.92), girder: rgb(0.38, 0.14, 0.10, 0.85)
            )
        case 6:
            return WorldTheme(
                skyline: .station,
                silhouette: rgb(0.07, 0.13, 0.22, 0.78), accent: rgb(0.15, 0.85, 1.0, 0.55),
                pole: rgb(0.24, 0.28, 0.38, 0.85), glow: .cyan,
                crate: rgb(0.16, 0.26, 0.36, 0.72), crateStripe: .cyan,
                foundation: rgb(0.08, 0.14, 0.22, 0.92), girder: rgb(0.18, 0.28, 0.38, 0.85)
            )
        case 7:
            return WorldTheme(
                skyline: .craters,
                silhouette: rgb(0.16, 0.18, 0.24, 0.58), accent: rgb(0.48, 0.56, 0.70, 0.45),
                pole: rgb(0.36, 0.40, 0.48, 0.85), glow: rgb(0.45, 0.88, 1.0),
                crate: rgb(0.24, 0.26, 0.34, 0.72), crateStripe: rgb(0.55, 0.90, 1.0),
                foundation: rgb(0.14, 0.15, 0.20, 0.92), girder: rgb(0.26, 0.28, 0.36, 0.85)
            )
        default:
            return WorldTheme(
                skyline: .cityWindows,
                silhouette: rgb(0.07, 0.08, 0.16, 0.78), accent: rgb(0.15, 0.92, 0.85, 0.55),
                pole: rgb(0.24, 0.28, 0.38, 0.85), glow: rgb(0.2, 0.95, 1.0),
                crate: rgb(0.20, 0.22, 0.30, 0.72), crateStripe: .cyan,
                foundation: rgb(0.09, 0.09, 0.15, 0.92), girder: rgb(0.16, 0.18, 0.26, 0.85)
            )
        }
    }
}
