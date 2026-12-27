<div align="center">

# 🌆 This is the End

**A 16-bit-style side-scrolling action platformer for iPhone & iPad, built in pure Swift.**

*Inspired by Super Mario World, Mega Man X and Contra III. Designed by **Parker Graham**, developed by **Ilhan Raja**.*

![Swift](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/iOS-15%2B-000000?logo=apple&logoColor=white)
![SpriteKit](https://img.shields.io/badge/Engine-SpriteKit-1575F9)
![Bazel](https://img.shields.io/badge/Build-Bazel%208-43A047?logo=bazel&logoColor=white)
![Levels](https://img.shields.io/badge/Campaign-3%20worlds%20%C2%B7%209%20levels-8E44AD)

<img src="screenshots/main_title.png" width="49%" alt="Main title"> <img src="screenshots/game_play.png" width="49%" alt="Gameplay">

</div>

---

Play as **Storm Six**, an armored soldier fighting through a neon cyberpunk city, frozen mountain peaks and a scorching desert. Run, gun, stomp, ride ferries across bottomless pits, and take down **Villain V** at the end of every world.

## 📖 Contents

- [✨ Highlights](#-highlights)
- [🗺️ The Campaign](#️-the-campaign)
- [👾 Enemy Roster](#-enemy-roster)
- [🎮 Controls](#-controls)
- [🏗️ Architecture](#️-architecture)
- [🧱 Level Format](#-level-format)
- [🚀 Build, Run & Test](#-build-run--test)
- [🤖 Autopilot Playtester](#-autopilot-playtester)
- [🎨 Art Pipeline](#-art-pipeline)
- [📁 Project Layout](#-project-layout)
- [🛣️ Roadmap](#️-roadmap)

---

## ✨ Highlights

| | |
| :--- | :--- |
| 🕹️ **Tight platforming** | Foot-sensor ground detection, coyote time, jump buffering, and no accidental mid-air jumps. Jump off rising lifts and ride ferries naturally. |
| 🗺️ **SNES-style level engine** | Levels are compact text "object streams" rasterized into a 1-byte-per-tile grid, with `O(1)` collision and AI queries. A full level is under 2 KB. |
| 👾 **Data-driven enemy AI** | A table of `EnemySpec`s, like SNES sprite behavior tables, plus five behavior routines: walker, crawler, turret, flyer and burrower. Telegraphed attacks give you time to react. |
| 🌍 **World-themed enemies** | Every world has its own creatures: police drones and turrets in the city, yetis and ice crawlers on the peaks, vultures and sandworms in the desert. |
| 👑 **Boss fights** | Villain V guards each world finale and gets an enraged Phase 2 at half health. |
| 🚧 **Moving platforms** | Platforms move on deterministic cosine curves (SNES sine-table style), so their position at any future moment is known exactly. |
| 🔊 **Procedural 16-bit audio** | `SoundEngine` synthesizes 13 sound effects and a looping chiptune soundtrack at runtime from square, triangle and sawtooth waves. No audio files. |
| 💥 **Juice** | Particle explosions, screen shake, combo multipliers, floating score text, parallax skylines and scenic props. |
| 🧪 **Automated playtesting** | Built-in autopilot plays every level with a ballistic jump solver. Plus XCTest level-geometry validation and an XCUITest end-to-end playtest. |

---

## 🗺️ The Campaign

Three worlds of three levels each. The third level of every world is a **Villain V boss arena**.

| World | Setting | Levels | Signature hazards |
| :---: | :--- | :--- | :--- |
| **1** | 🌃 Neon City at night | Neon Outskirts · Skyline Rooftops · **Reactor Core** 👑 | Street pits, gapped skyline ferries, crane elevator, jump-pad rooftop routes |
| **2** | 🏔️ Frozen Peaks | Canyon Outpost · Mesa Gauntlet · **Iron Citadel** 👑 | Crumbling ice bridges, vertical lifts, moat pits, ferry chains |
| **3** | 🏜️ Desert canyon | Docking Bay · Solar Array · **Command Deck** 👑 | Hull breaches, orbital lifts, crumbling catwalks, sandworm ambushes |

Levels contain mystery and coin blocks, destructible wood crates, metal blocks, laser spikes, jump pads, crumbling bridges, moving ferries and lifts, mid-level checkpoints, upper bonus routes, and an animated exit portal.

---

## 👾 Enemy Roster

<div align="center">
<img src="screenshots/enemies_roster.png" alt="Security Drone, Sentry Turret, Frost Yeti, Ice Crawler, Desert Vulture, Sandworm, Villain V">
</div>

| Enemy | World | Behavior | How to beat it |
| :--- | :---: | :--- | :--- |
| **Taser Bot** | All | Patrols and fires fast electric bolts | Shoot or stomp |
| **Missile Bot** | All | Slow, heavy artillery bot with a long wind-up | Close the gap during the telegraph |
| **Alien A** | All | Fast plasma-spitting alien that leaps gaps | Shoot or stomp |
| **Security Drone** | 🌃 1 | Hovers on a sine wave, flashes red, then dive-bombs you | Keep moving and shoot it in its dive |
| **Sentry Turret** | 🌃 1 | Stationary gun that fires 3-shot bursts | Jump the burst. Armored: stomps only chip it |
| **Frost Yeti** | 🏔️ 2 | Crouches, then pounces in huge arcs | Shoot it while it's crouched |
| **Ice Crawler** | 🏔️ 2 | Icicle-shelled crawler that charges when close | **Don't stomp it!** Shoot it |
| **Desert Vulture** | 🏜️ 3 | Circles overhead, then swoops faster than a drone | Time your shots on the swoop |
| **Sandworm** | 🏜️ 3 | A harmless-looking sand mound that erupts when you're near | Back off, then shoot it while it's up |
| **Villain V** 👑 | Bosses | Fires missile salvos; enraged at 50% HP with faster double shots | Dodge salvos and keep firing |

Enemies are sized from their art's true aspect ratio, so sprites are never squashed or stretched.

---

## 🎮 Controls

On-screen multitouch buttons let you run, jump and shoot at the same time.

| Button | Action |
| :--- | :--- |
| ⬅️ ➡️ | Run left / right (full air control) |
| **JUMP** | Jump, with coyote time and a jump buffer so taps never get dropped |
| **FIRE** | Shoot in your facing direction. Hold while running to run-and-gun |
| ⏸️ | Pause menu (Resume · Save & Quit · Quit · Store) |

**Tip:** land on top of an enemy to stomp it and bounce, Mario-style. Chained stomps build a combo multiplier.

---

## 🏗️ Architecture

The app follows **Model–View–Controller**: UIKit controllers handle menus and navigation, and a single SpriteKit `GameScene` runs the gameplay.

```mermaid
flowchart LR
    Root["TITEViewController<br/>(root container)"] --> Main["MainMenuViewController"]
    Main -->|Help| Help["HelpMenuVC<br/>(Field Manual)"]
    Main -->|Settings| Settings["SettingsMenuVC"]
    Main -->|Play| Select["GameStateMenuVC<br/>(5 save slots)"]
    Select -->|Store| Store["StoreViewController"]
    Select -->|Play slot| Loading["LoadingGameScreenVC"]
    Loading --> Game["GameInstanceVC<br/>+ GameScene"]
    Game -->|Pause / Game Over /<br/>Level Complete| Interrupt["InterruptGameMenuVC"]
    Interrupt -->|Resume / Retry / Next| Game
    Interrupt -->|Quit| Select
```

```mermaid
flowchart TD
    File[".level file"] -->|GameLevel.parse| Level["GameLevel<br/>TileGrid (UInt8) + spawn tables"]
    Level --> Scene["GameScene"]
    Scene --> Player["Player<br/>(state machine + foot sensor)"]
    Scene --> Enemies["Enemy × N<br/>(EnemySpec + behavior routine)"]
    Scene --> Platforms["Static spans · ferries · lifts<br/>(cosine motion)"]
    Scene --> FX["ParticleFX · LevelDecor · SoundEngine"]
    Enemies -->|"O(1) ledge / wall / LOS queries"| Level
```

| Layer | Key types |
| :--- | :--- |
| `src/app` | `AppDelegate`, `GameAPI` (physics categories, notifications, helpers), `SoundEngine` (procedural audio) |
| `src/models` | `GameData` (save slots), `Player`, `Enemy` + `EnemySpec`, `GameLevel` + `TileGrid`, `Block`, `Bullet`, `Coin`, `PowerUp`, `Badge`, `Achievement` |
| `src/views` | `GameScene`, `LevelDecor`, `ParticleFX`, `GameInfoPanel`, `SKNumberNode`, `SKButton`, `GameStateView` |
| `src/controllers` | One `UIViewController` per screen or overlay (see the diagram above) |

Every public type and method has `///` doc comments, so you can generate API docs with DocC or Doxygen.

<details>
<summary><b>Physics categories</b></summary>

| Category | Bit | Used by |
| :--- | :---: | :--- |
| `player` | 0 | Storm Six |
| `platform` | 1 | Static spans, ferries, lifts |
| `level` | 2 | Level bounds |
| `enemy` | 3 | All enemies |
| `block` | 4 | Mystery / coin / wood / metal blocks |
| `item` | 5 | Coins, power-ups, badges |
| `bullet` | 6 | Player shots |
| `enemyBullet` | 7 | Enemy shots |
| `goal` | 8 | Exit portal |
| `hazard` | 9 | Laser spikes |
| `checkpoint` | 10 | Checkpoint beacons |
| `jumpPad` | 11 | Jump pads |
| `fallingBridge` | 12 | Crumbling bridges |

</details>

<details>
<summary><b>Persistence</b></summary>

Save slots (`GameData0`–`GameData4`), the player profile and settings are stored with `NSKeyedArchiver` + `NSSecureCoding` in the app's Documents directory. Each slot tracks world, level, lives, health, score, coins, kills, shots fired, power-ups and badges. Game Center achievements cover coins, kills, shots fired and badges used.

</details>

---

## 🧱 Level Format

Levels live in [`resources/levels/`](resources/levels) as tiny, human-readable `.level` files modeled on how **Super Mario World** stored levels: a header plus a stream of run-length objects. Empty air costs zero bytes.

```text
HEADER 1 1 7 18 background1 platform1   # world, level, screens, height, background, tileset
T NEON OUTSKIRTS
SPAWN 1 2
GOAL 107 2

P 40 0 2                  # solid pier: col 40, row 0, 2 tiles long
M 43 0 2 2 0 3.0          # 2-wide ferry gliding 2 tiles right and back every 3.0 s
F 37 0 3                  # crumbling bridge
H 21 1 1                  # laser spike
J 15 1                    # jump pad
B 4 6 mystery 1           # mystery block
E 20 1 securityDrone      # enemy spawn
CHECKPOINT 58 1
```

📘 The full spec, every directive, the enemy kinds and the fair-design rules are in **[docs/LEVEL_FORMAT.md](docs/LEVEL_FORMAT.md)**.

---

## 🚀 Build, Run & Test

**Requirements:** macOS with Xcode (including an iOS Simulator runtime) and **Bazel 8+** (`brew install bazel`).

```sh
# Build the app (bazel-bin/ThisIsTheEnd.ipa)
bazel build //:ThisIsTheEnd

# Build & launch in the iOS Simulator
bazel run //:ThisIsTheEnd

# Unit tests (game data, parser, level geometry validator, AI, physics, audio)
bazel test //tests:ThisIsTheEndTests

# End-to-end UI playtest (menus → save slot → gameplay → pause → save & quit)
bazel test //tests:ThisIsTheEndUITests
```

> [!TIP]
> If your simulator runtime doesn't match your Xcode SDK, pass it explicitly, or put these flags in a git-ignored `.bazelrc.user`:
> ```sh
> bazel test //... --ios_simulator_version=26.2 --ios_simulator_device="iPhone 17"
> ```

<details>
<summary><b>What the tests cover</b></summary>

- **Persistence:** save/load round-trips and invalid slots
- **Level engine:** parser, tile grid, sorted spawn tables, all 9 campaign levels loading cleanly
- **Level geometry validator:** every level is checked for enough headroom between stacked platforms, overhead blocks and enemy ceilings, so the player never gets wedged
- **Enemy AI:** ledge turning, off-screen sleep, attack telegraphs, hit-stun, smooth patrols
- **Player:** damage, invulnerability frames, shield absorption
- **Engine bits:** AABB collision, `SKNumberNode` edge cases, `SKButton` touch-cancel, every sound effect
- **UI playtest:** a full simulator journey through menus, gameplay and save & quit

</details>

---

## 🤖 Autopilot Playtester

The game ships with a built-in bot that plays levels on its own. It's used to make sure every level can actually be beaten.

```sh
xcrun simctl launch booted com.YungRaj.This-is-the-End --record-demo --demo-level 2-3
```

- **Jump solver:** at every gap, it simulates its own jump arc against each reachable ledge and moving platform, using their exact future positions, and jumps only when a safe landing exists.
- **Air control:** in the air it keeps steering toward where the target will be when it lands.
- **Self-calibrating:** it measures real gravity and jump launch speed while playing instead of using hard-coded numbers.
- **Logging:** it writes level-complete and death events to `/tmp`, so you can run batch playtests across simulators.

This bot found several real level-design bugs, including a crumbling bridge in front of a ferry and a jump pad that launched the player over the exit portal. Those rules are now written down in the level spec.

---

## 🎨 Art Pipeline

All art is chunky pixel art drawn with nearest-neighbor filtering. The world-themed enemies were painted as sprite sheets on a magenta background and converted with a small tool:

```sh
swift tools/process_sprite_sheet.swift tools/art_sources/frostYeti_sheet.jpg \
    resources/imgs/char right 220 frostYeti_crouch frostYeti_jump
```

It removes the magenta (cleaning up JPEG halos), splits the frames, aligns every frame of an animation on a shared canvas, and downsamples to crisp, hard-edged pixels. Source sheets are kept in [`tools/art_sources/`](tools/art_sources).

---

## 📁 Project Layout

```text
This-is-the-End/
├── BUILD.bazel · MODULE.bazel     # Bazel (rules_apple 5.5 · rules_swift 4.4 · apple_support 2.13)
├── docs/LEVEL_FORMAT.md           # Level format spec & design rules
├── resources/
│   ├── levels/                    # w1_l1 … w3_l3 .level files
│   ├── imgs/                      # Sprites, tiles, backgrounds, UI (bundled flat by Bazel)
│   └── Info.plist · GameContents.plist · LaunchScreen.xib · Images.xcassets
├── src/
│   ├── app/                       # Entry point, GameAPI, SoundEngine
│   ├── models/                    # Player, Enemy, GameLevel, GameData, items
│   ├── views/                     # GameScene, LevelDecor, ParticleFX, HUD nodes
│   └── controllers/               # One view controller per screen
├── tests/                         # XCTest unit suite + XCUITest playtest
├── tools/                         # Sprite-sheet processor, projectile sprites, art sources
└── screenshots/
```

---

## 🛣️ Roadmap

- [x] Swift port with Bazel build and MVC layout
- [x] SNES-style `.level` engine with 9 hand-built levels
- [x] Data-driven enemy AI, world-themed enemies, Villain V boss phases
- [x] Moving platforms, crumbling bridges, jump pads, checkpoints
- [x] Procedural chiptune audio and particle effects
- [x] Automated level validation and autopilot playtests
- [ ] Rename World 2 and World 3 levels to match their frozen and desert settings
- [ ] Worlds 4–7 (backgrounds and tilesets already in `resources/imgs`)
- [ ] Attract-mode demo on the title screen using the autopilot
- [ ] Dedicated iPad HUD layout
- [ ] Store purchases and story cutscenes

<div align="center">

---

*Made with ❤️, SpriteKit, and a lot of pixel-perfect jumping.*

</div>
