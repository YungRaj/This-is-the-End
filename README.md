# This is the End

A 2D side-scrolling action platformer for iOS (iPhone and iPad), inspired by *Super Mario World* (SNES). Designed by **Parker Graham** and developed by **Ilhan Raja**.

Play as **Storm Six**, a custom armed protagonist fighting alien and robotic enemies across multiple worlds, collecting coins, power-ups, and badges while tracking progress across save slots and Game Center achievements.

**Completion Rate:** ~70%  
**Platform:** iOS 15.0+ (iPhone & iPad, Landscape)  
**Language:** Objective-C (ARC)  
**Build System:** Bazel 8+ (Bzlmod + `rules_apple`)

---

## Table of Contents

- [Screenshots](#screenshots)
- [Gameplay Mechanics](#gameplay-mechanics)
  - [Controls](#controls)
  - [Player State Machine](#player-state-machine)
  - [Physics & Collision System](#physics--collision-system)
  - [Collectibles, Power-Ups, Badges & Achievements](#collectibles-power-ups-badges--achievements)
- [Architecture (MVC)](#architecture-mvc)
  - [Directory Layout](#directory-layout)
  - [Screen Navigation Flow](#screen-navigation-flow)
  - [Class Reference](#class-reference)
  - [Notification & Event Bus](#notification--event-bus)
  - [Persistence & Serialization](#persistence--serialization)
- [Assets & Resource Pipeline](#assets--resource-pipeline)
- [Building, Running & Testing (Bazel)](#building-running--testing-bazel)
  - [Prerequisites](#prerequisites)
  - [Common Commands](#common-commands)
  - [Bazel Target Architecture](#bazel-target-architecture)
  - [Troubleshooting](#troubleshooting)
- [Testing Suite](#testing-suite)
- [Code Style & Static Analysis](#code-style--static-analysis)
- [Roadmap & Remaining Work (~30%)](#roadmap--remaining-work-30)

---

## Screenshots

| Main Title | Select Game Menu |
| :---: | :---: |
| ![Main Title](screenshots/main_title.png) | ![Select Game Menu](screenshots/select_game_menu.png) |
| *11-frame animated pixel-art title screen with Play, Help, and Settings* | *5 save slots with world thumbnails, Create/New/Play actions, and Store access* |

| Loading Screen | Gameplay |
| :---: | :---: |
| ![Loading Screen](screenshots/loading_game.png) | ![Gameplay](screenshots/game_play.png) |
| *21-frame animated firing-range loading sequence with cancel option* | *SpriteKit side-scrolling combat with HUD, mystery blocks, enemies, and touch controls* |

---

## Gameplay Mechanics

### Controls

All gameplay inputs are handled by translucent on-screen `SKButton` controls rendered directly inside `GameScene` with multitouch enabled (allowing simultaneous run-and-gun and jumping):

| Control | Position (Landscape) | Action |
| :--- | :--- | :--- |
| **Fire** | Bottom-left | Fires a projectile (`player_bullet`) in Storm Six's facing direction; can be held while walking for run-and-gun (`moveAndAttack`). |
| **Jump** | Bottom-left (next to Fire) | Applies a vertical physics impulse scaled to screen height, runs the 6-frame jump animation, and awards `+2` score. |
| **Left Arrow** | Bottom-right | Flips Storm Six (`xScale = -1.0`) and moves left with an 8-frame walk cycle. |
| **Right Arrow** | Bottom-right (far right) | Faces Storm Six right (`xScale = 1.0`) and moves right with an 8-frame walk cycle. |
| **Pause** | Top-left | Pauses the `SKView` and presents the `InterruptGameMenuVC` pause overlay. |

> `SKButton` handles `touchesBegan`, `touchesEnded`, and `touchesCancelled` so controls never get stuck if a finger drags off a button or a system gesture interrupts input.

### Player State Machine

`Player` (`src/models/Player.m`) manages movement and combat through a 6-state finite state machine evaluated every frame in `-[Player action]`:

```mermaid
stateDiagram-v2
    [*] --> Standing
    Standing --> Walking : Move
    Standing --> Fire : Fire
    Standing --> FireAndWalking : Move + Fire
    Standing --> Jumping : Jump
    Standing --> Idle : Airborne (dy != 0)

    Idle --> Standing : Landed (dy ≈ 0)
    Idle --> Walking : Move
    Idle --> Fire : Fire
    Idle --> FireAndWalking : Move + Fire

    Walking --> FireAndWalking : Fire
    Walking --> Jumping : Jump (if standing)
    Walking --> Standing : Release (if standing)
    Walking --> Idle : Release (if airborne)

    Fire --> FireAndWalking : Move
    Fire --> Walking : Move (release Fire)
    Fire --> Jumping : Jump (if standing, release Fire)
    Fire --> Standing : Animation complete (if standing)

    FireAndWalking --> Fire : Release Move
    FireAndWalking --> Walking : Release Fire
    FireAndWalking --> Jumping : Jump (if standing)
    FireAndWalking --> Standing : Release both

    Jumping --> Fire : Fire mid-air
    Jumping --> FireAndWalking : Move + Fire mid-air
    Jumping --> Standing : Landing complete
```

### Physics & Collision System

SpriteKit physics categories are defined in `src/app/GameAPI.h` using disjoint bitmasks:

| Bitmask | Value | Assigned To |
| :--- | :---: | :--- |
| `playerMask` | `0x1 << 0` | `Player` (Storm Six) |
| `platformMask` | `0x1 << 1` | `Platform` tiles |
| `levelMask` | `0x1 << 2` | Level boundary nodes |
| `enemyMask` | `0x1 << 3` | `Enemy` instances (`taserBot`, `missileBot`, `alienA`) |
| `blockMask` | `0x1 << 4` | Interactive `Block` nodes (mystery blocks) |
| `itemMask` | `0x1 << 5` | Collectable items (`Coin`, `PowerUp`, `Badge`) |
| `bulletMask` | `0x1 << 6` | Player projectiles (`Bullet`) |

**Contact Resolution (`-[GameScene didBeginContact:]`):**
- **Player vs. Enemy:** If the player's origin is above the enemy's center (`player.frame.origin.y >= enemy.position.y`), the player stomps and destroys the enemy (`kills += 1`); otherwise, the player triggers `-[Player death]` (5-frame death animation → `Game Over`).
- **Bullet vs. Enemy:** Destroys the enemy with a 6-frame explosion animation, increments `kills`, and removes the bullet.
- **Bullet vs. Terrain/Block:** Triggers `-[Bullet explode]` at the impact point and removes the bullet.
- **Player vs. Block:** If hit from underneath within the block's horizontal bounds, calls `-[Block activateBlock]`, animating the mystery block and spawning a randomized collectible above it.
- **Player vs. Item:** Activates the `CollectableItem` (`Coin`, `PowerUp`, or `Badge`), plays the 3-frame sparkle pickup animation, and updates `GameData`.
- **Out of Bounds:** If Storm Six falls outside the scene bounds (`![self intersectsNode:scene]`), `-[GameScene gameOver]` is triggered.

### Collectibles, Power-Ups, Badges & Achievements

When a mystery block (`BlockTypeMystery`) is activated, `randomItem()` in `src/app/GameAPI.m` spawns a collectible (`Badge`, `PowerUp`, or `Coin`) with horizontal launch velocity.

#### Power-Ups (`PowerUpType` — 5 total)
| Enum | Asset Prefix | Description |
| :--- | :--- | :--- |
| `Health` | `Health1–4.png` | Health restoration / boost |
| `Attack` | `Attack1–4.png` | Attack power increase |
| `Defense` | `Defense1–4.png` | Defense boost |
| `Jump` | `Jump1–4.png` | Enhanced jump ability |
| `Run` | `Run1–4.png` | Movement speed boost |

#### Badges (`BadgeType` — 15 total)
| Badge | Identifier | Badge | Identifier | Badge | Identifier |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `AttackBadge` | `Attack` | `LastStandBadge` | `LastStand` | `DownEnemyABadge` | `DownEnemyA` |
| `AUpDDownBadge` | `AUpDDown` | `HealthBadge` | `Health` | `RunBadge` | `Run` |
| `DUpADownBadge` | `DUpADown` | `RestoreHealthBadge` | `RestoreHealth` | `JumpBadge` | `Jump` |
| `CloseCallBadge` | `CloseCall` | `CoinBadge` | `Coin` | `JumpAttackBadge` | `JumpAttack` |
| `DodgeAttackBadge` | `DodgeAttack` | `PlusPUpTimeBadge` | `PlusPUpTime` | `GodBadge` | `God` |

#### Game Center Achievements (`GameAchievement` — 14 total)
| Category | Identifiers (`src/models/Achievement.m`) |
| :--- | :--- |
| **Coins Collected** | `OneHundredCoins`, `OneThousandCoins`, `TenThousandCoins` |
| **Enemies Defeated** | `FiftyKills`, `TwoHundredFiftyKills`, `OneThousandKills`, `TenThousandKills` |
| **Shots Fired** | `OneThousandShotsFired`, `TenThousandShotsFired`, `OneHundredThousandShotsFired`, `OneMillionShotsFired` |
| **Badges Used** | `TenBadgesUsed`, `TwentyFiveBadgesUsed`, `OneHundredBadgesUsed` |

---

## Architecture (MVC)

### Directory Layout

```text
This-is-the-End/
├── .bazelrc                        # Bazel defaults + optional .bazelrc.user import
├── .clang-format                   # Code formatting rules (Chromium-based, 4-space indent)
├── .clang-tidy                     # Clang static analysis configuration
├── .gitignore                      # Ignores macOS metadata, /bazel-* symlinks, .bazelrc.user
├── BUILD.bazel                     # Root Bazel package: Resources, AppLib, Main, ThisIsTheEnd
├── MODULE.bazel                    # Bzlmod dependencies (apple_support, rules_apple, rules_cc)
├── MODULE.bazel.lock               # Reproducible Bzlmod lockfile
├── README.md
├── screenshots/                    # README screenshots
├── resources/                      # App bundle assets & metadata
│   ├── Info.plist                  # Bundle config, landscape orientation, GameKit capability
│   ├── GameContents.plist          # World/level/monster/story configuration plist
│   ├── LaunchScreen.xib            # Launch storyboard
│   ├── Images.xcassets/            # iOS 15+ AppIcon asset catalog (iPhone, iPad, 1024px)
│   └── imgs/                       # All 2D pixel-art sprites & UI graphics
│       ├── animations/             # Explosions (1–6), sparkles (1–3), player_bullet
│       ├── backgrounds/            # Worlds 1–7 backgrounds, 3-panel parallax sets, thumbnails
│       ├── badges/                 # 15 badge icons
│       ├── blocks/                 # Mystery block idle & activation frames (1–3)
│       ├── buttons/                # UI buttons, arrows, pause/play/retry/shop symbols, borders
│       ├── char/                   # Enemies (alienA, missileBot, taserBot), Storm Six, villain
│       ├── gameStateMenu/          # Save slot labels (gamestate0–4)
│       ├── gameText/               # HUD labels (coinsw, healthw, levelw, livesw, scorew, worldw)
│       ├── loadingScreen/          # 21-frame firing-range animation (ls1–21)
│       ├── menu/                   # 11-frame main menu animation (mm1–11) & launchscreen@1x/2x/3x
│       ├── numbers/                # Pixel digits (1–9, 0w–9w)
│       ├── platforms/              # World 1–7 platform tiles (platform1–7)
│       ├── powerups/               # Animated power-up & coin frames (1–4 each)
│       └── storeitems/             # Store headers & coin bundle graphics
├── src/
│   ├── app/                        # Entrypoint, lifecycle, shared constants & utilities
│   ├── models/                     # Game state, persistence, entities, protocols
│   ├── views/                      # SpriteKit scenes, HUD nodes, custom UIViews
│   └── controllers/                # UIViewControllers for every screen & overlay
└── tests/
    ├── BUILD.bazel                 # Unit test (ios_unit_test) & UI test (ios_ui_test) targets
    ├── This_is_the_End_Tests.m     # XCTest unit test suite
    └── This_is_the_End_UITests.m   # XCUITest end-to-end simulator playtest
```

### Screen Navigation Flow

`TITEViewController` acts as the single root container view controller, swapping child view controllers with CoreAnimation `CATransition` and `UIViewController` transitions:

```mermaid
flowchart LR
    Root["TITEViewController (Root Container)"] --> Main["MainMenuViewController"]
    Main -->|Help| Help["HelpMenuVC"]
    Main -->|Settings| Settings["SettingsMenuVC"]
    Main -->|Play| Select["GameStateMenuVC (5 Save Slots)"]
    Help -->|Back| Main
    Settings -->|Back| Main
    Select -->|Back| Main
    Select -->|Store Icon| Store["StoreViewController (Overlay)"]
    Store -->|Back| Select
    Select -->|Play Slot| Loading["LoadingGameScreenVC"]
    Loading -->|Cancel| Select
    Loading -->|Ready| Game["GameInstanceVC + GameScene (SpriteKit)"]
    Game -->|Pause / Background| Pause["InterruptGameMenuVC (Paused)"]
    Game -->|Player Death / Fall| Over["InterruptGameMenuVC (Game Over)"]
    Pause -->|Play| Game
    Pause -->|Save & Quit / Quit| Select
    Over -->|Retry| Game
    Over -->|Quit| Select
```

### Class Reference

#### `src/app` — Application Core & Utilities
| File | Responsibility |
| :--- | :--- |
| `main.m` | Standard iOS `UIApplicationMain` entrypoint launching `AppDelegate`. |
| `AppDelegate.h/.m` | Initializes the landscape-normalized `UIWindow`, installs `TITEViewController`, copies `GameContents.plist` to `NSCachesDirectory`, and dispatches pause/resume notifications on resign/background/foreground transitions. |
| `GameAPI.h/.m` | Defines physics bitmasks, `NSNotificationCenter` keys, power-up/badge string constants, AABB collision helpers (`checkCollision`, `checkAllCollisions`), and collectible factory functions (`randomItem`, `randomPowerUp`, `randomBadge`, `newCoin`). |
| `UIImage+Color.h/.m` | `UIImage` category providing `+[UIImage imageNamed:withColor:]` for color-burn image tinting. |

#### `src/models` — Data Models & Game Entities
| File | Responsibility |
| :--- | :--- |
| `GameData.h/.m` | `NSSecureCoding` save-slot model storing `worlds`, `levels`, `lives`, `health`, `score`, `coins`, `kills`, `shotsFired`, `powerUps`, and `badges`. Posts HUD update notifications when stats mutate. |
| `Player.h/.m` | Storm Six `SKSpriteNode` subclass implementing `<MovingObject, BulletDelegate, NSSecureCoding>`. Runs the movement/combat state machine, manages active bullets, and reports `GKAchievement` unlocks. |
| `PlayerSettings.h/.m` | `NSSecureCoding` model for persisting player preferences in `NSDocumentDirectory`. |
| `GameLevel.h/.m` | Data container for structured level definitions (planned for `GameContents.plist` loading). |
| `Enemy.h/.m` | `SKSpriteNode <MovingObject>` representing alien, robot, and cyborg enemies with texture-based physics bodies and explosion death sequences. |
| `Bullet.h/.m` | Player projectile with gravity-free physics, spawn-point collision check, and explosion animation on impact. |
| `Block.h/.m` | Interactive mystery block that animates on underside impact and spawns randomized collectibles. |
| `Platform.h/.m` | Static physics platform sprite node. |
| `Coin.h/.m` | Spinning animated collectible coin (`<CollectableItem>`) that increments `GameData.coins`. |
| `Badge.h/.m` | `NSSecureCoding` collectible badge (`<CollectableItem>`) added to `GameData.badges`. |
| `PowerUp.h/.m` | `NSSecureCoding` animated collectible power-up (`<CollectableItem>`) added to `GameData.powerUps`. |
| `Achievement.h/.m` | `GKAchievement` subclass mapping string identifiers to the 14 `GameAchievement` milestones. |
| `MovingObject.h` | Protocol (`action`, `move`, `attack`, `moveAndAttack`, `jump`, `death`) shared by `Player` and `Enemy`. |
| `CollectableItem.h` | Protocol (`activate`) shared by `Coin`, `Badge`, and `PowerUp`. |
| `BulletDelegate.h` | Delegate protocol (`removeBullet:`) used by `Bullet` to notify `Player` upon removal. |

#### `src/views` — SpriteKit Scenes & Custom Views
| File | Responsibility |
| :--- | :--- |
| `GameScene.h/.m` | Main `SKScene <SKPhysicsContactDelegate>` hosting the scrolling `level` node, 3-panel parallax backgrounds, platforms, mystery blocks, enemies, player, HUD panels, touch controls, camera centering, and physics contact resolution. |
| `GameInfoPanel.h/.m` | Composite `SKSpriteNode` pairing a pixel-art label (`worldw`, `levelw`, `livesw`, `healthw`, `scorew`, `coinsw`) with an `SKNumberNode` that listens to `NSNotificationCenter` for live updates. |
| `SKNumberNode.h/.m` | Renders arbitrary integers using pixel digit textures (`0w–9w`), supporting optional zero-padding (for Score), bounds-safe digit clamping, and automatic clearing when digit count decreases. |
| `SKButton.h/.m` | Interactive `SKSpriteNode` button with highlight blend feedback and clean `touchesEnded`/`touchesCancelled` state reset. |
| `GameStateView.h/.m` | Custom `UIView` card representing a single save slot (empty `CREATE` state vs. populated `WORLD N` thumbnail + `PLAY`/`NEW` buttons). |

#### `src/controllers` — View Controllers
| File | Responsibility |
| :--- | :--- |
| `TITEViewController.h/.m` | Root container VC holding the active `GameData` selection, `gameCenterEnabled` flag, and `kGameNotificationSave` listener. |
| `MainMenuViewController.h/.m` | Hosts the 11-frame animated title screen, Game Center `GKLocalPlayer` authentication, and navigation to Play, Help, and Settings. |
| `GameStateMenuVC.h/.m` | Displays 5 `GameStateView` slots, handles slot creation/overwrite via `UIAlertController`, and launches the Store overlay or Loading screen. |
| `LoadingGameScreenVC.h/.m` | Plays the 21-frame firing-range animation while instantiating `GameInstanceVC`, supporting cancellation back to the Select Game menu. |
| `GameInstanceVC.h/.m` | Hosts the `SKView` presenting `GameScene`, listens for pause/resume/game-over notifications, and presents `InterruptGameMenuVC` without stacking duplicate overlays. |
| `InterruptGameMenuVC.h/.m` | Modal overlay for **Paused** (`Play`, `Save and Quit`, `Quit`, `Store`) and **Game Over** (`Retry`, `Quit`, `Store`) states. |
| `StoreViewController.h/.m` | Animated slide-in overlay displaying a 3-column `UIScrollView` catalog of Coins, Power-Ups, and Badges. |
| `HelpMenuVC.h/.m` | Help menu shell with striped border chrome and Back navigation. |
| `SettingsMenuVC.h/.m` | Settings menu shell with striped border chrome and Back navigation. |

### Notification & Event Bus

Decoupled communication between models, SpriteKit scenes, and view controllers uses `NSNotificationCenter` constants declared in `src/app/GameAPI.h`:

| Notification Key | Publisher | Subscriber(s) | Purpose |
| :--- | :--- | :--- | :--- |
| `kGameNotificationWorld` | `GameData` | `GameInfoPanel` | Updates World HUD value |
| `kGameNotificationLevel` | `GameData` | `GameInfoPanel` | Updates Level HUD value |
| `kGameNotificationLives` | `GameData` | `GameInfoPanel` | Updates Lives HUD value |
| `kGameNotificationHealth` | `GameData` | `GameInfoPanel` | Updates Health HUD value |
| `kGameNotificationScore` | `GameData` | `GameInfoPanel` | Updates Score HUD value |
| `kGameNotificationCoins` | `GameData` | `GameInfoPanel` | Updates Coins HUD value |
| `kGameNotificationPause` | `GameScene` | `GameInstanceVC` | Presents Pause menu overlay |
| `kGameNotificationResume` | `InterruptGameMenuVC` | `GameInstanceVC` | Unpauses `SKView` |
| `kGameNotificationOver` | `GameScene` | `GameInstanceVC` | Presents Game Over overlay |
| `kGameNotificationSave` | `InterruptGameMenuVC` | `TITEViewController` | Saves active `GameData` to disk |
| `kMainMenuPauseFrame` | `AppDelegate` | `MainMenuViewController` | Pauses title animation timer |
| `kMainMenuResumeFrame` | `AppDelegate` | `MainMenuViewController` | Resumes title animation timer |

### Persistence & Serialization

All persistent data uses `NSKeyedArchiver` / `NSKeyedUnarchiver` with **`NSSecureCoding`**:

| Artifact | Location | Model Class | Contents |
| :--- | :--- | :--- | :--- |
| `GameData0`–`GameData4` | `NSDocumentDirectory` | `GameData` | `worlds`, `levels`, `lives`, `health`, `score`, `coins`, `kills`, `shotsFired`, `powerUps` (`PowerUp`), `badges` (`Badge`) |
| `player` | `NSDocumentDirectory` | `Player` | `highScore`, `achievements` (`Achievement`) |
| `PlayerSettings` | `NSDocumentDirectory` | `PlayerSettings` | User settings |
| `GameContents.plist` | `NSCachesDirectory` | Copied by `AppDelegate` | Working copy of bundled world/level definitions |

---

## Assets & Resource Pipeline

All game assets live under `resources/` and are bundled automatically by Bazel:
- **`resources/imgs/**/*.png` + `resources/GameContents.plist`:** Collected by `apple_resource_group(name = "Resources")` and flattened into the `.app` bundle root so `[SKTexture textureWithImageNamed:...]` and `[[NSBundle mainBundle] pathForResource:...]` resolve by filename without subdirectory prefixes.
- **`resources/Images.xcassets/AppIcon.appiconset/`:** Contains valid iOS 15+ iPhone (`29@2x/3x`, `40@2x/3x`, `60@2x/3x`), iPad (`29@2x`, `40@2x`, `76@2x`, `83.5@2x`), and App Store (`1024x1024`) icons compiled by `actool` with zero warnings.
- **`resources/LaunchScreen.xib`:** Compiled via `ibtool` and wired to `launch_storyboard` in `ios_application`.

---

## Building, Running & Testing (Bazel)

### Prerequisites
- **macOS** with **Xcode** installed (including an iOS Simulator runtime)
- **Bazel 8+** (e.g., `brew install bazel`)
- Optional: **clang-format** (`brew install llvm` or `brew install clang-format`)

### Common Commands

```sh
# Build the iOS application bundle (outputs bazel-bin/ThisIsTheEnd.ipa)
bazel build //:ThisIsTheEnd

# Build and launch the game directly in the iOS Simulator
bazel run //:ThisIsTheEnd

# Run the XCTest unit test suite
bazel test //tests:ThisIsTheEndTests

# Run the XCUITest end-to-end simulator playtest
bazel test //tests:ThisIsTheEndUITests

# Run all unit and UI tests
bazel test //...
```

### Bazel Target Architecture

- **`MODULE.bazel`:** Declares `apple_support` (`2.13.0`) before `rules_cc` (`0.2.29`) so Apple's Clang/Xcode toolchains register with precedence, alongside `rules_apple` (`5.5.0`).
- **Apple Transition Hygiene:** Internal `objc_library` and `apple_resource_group` targets (`//:Resources`, `//:AppLib`, `//:Main`, `//tests:ThisIsTheEndTestsLib`, `//tests:ThisIsTheEndUITestsLib`) are tagged `manual` so `bazel build //...` and `bazel test //...` always compile them through the `ios_application` / `ios_unit_test` / `ios_ui_test` iOS platform transitions rather than targeting macOS.
- **Header Search Isolation:** Project subdirectories (`src/app`, `src/models`, `src/views`, `src/controllers`) are passed via `-iquote` in `copts` rather than `includes` (`-isystem`), preventing `src/models/Block.h` from shadowing the system `<Block.h>` header imported by `CoreFoundation`.

### Troubleshooting

- **Simulator Runtime Mismatch (`RuntimeError: no matching runtimes found`):**  
  If your installed iOS Simulator runtime version differs from your Xcode SDK version, pass the installed runtime explicitly:
  ```sh
  bazel test //... --ios_simulator_version=26.2 --ios_simulator_device="iPhone 17"
  ```
  You can persist this locally without modifying tracked files by creating a git-ignored `.bazelrc.user`:
  ```text
  test --ios_simulator_version=26.2
  test --ios_simulator_device=iPhone 17
  ```
- **Inspecting available simulators:**
  ```sh
  xcrun simctl list devices available
  ```

---

## Testing Suite

### Unit Tests (`tests/This_is_the_End_Tests.m` → `//tests:ThisIsTheEndTests`)
1. `testGameDataSaveAndLoadPreservesState` — Verifies full round-trip `NSSecureCoding` persistence of worlds, levels, lives, health, score, coins, kills, shots fired, badges, and power-ups.
2. `testGameDataInvalidStateReturnsNil` — Verifies out-of-range save slots (`-1`, `5`) safely return `nil`.
3. `testPlayerSecureCodingInitializesBullets` — Verifies decoded `Player` instances preserve `highScore` and initialize a non-nil `bullets` array.
4. `testSKNumberNodeHandlesEdgeCasesWithoutCrashing` — Verifies `0`, shrinking digit counts (`100` → `9`), overflow digits, negative values, and zero-padded score formatting.
5. `testCheckCollisionDetectsOverlap` — Verifies AABB overlap detection in `GameAPI`.
6. `testSKButtonResetsOnTouchCancel` — Verifies `SKButton` clears `isSelected` on `touchesCancelled:withEvent:`.

### End-to-End UI Playtest (`tests/This_is_the_End_UITests.m` → `//tests:ThisIsTheEndUITests`)
Launches the app in the iOS Simulator and exercises the full player journey:
1. Main Menu → Help → Back → Settings → Back
2. Main Menu → Select Game Menu → Store Overlay → Back
3. Create Save Slot 0 → Play → Animated Loading Screen → `GameScene`
4. Fire weapon (eliminates TaserBot with explosion), Jump (increments score), Walk Right, Walk Left
5. Pause → Resume → Pause → Save and Quit → returns to Select Game Menu with saved slot intact

---

## Code Style & Static Analysis

- **Formatting (`.clang-format`):** Chromium-based style with `IndentWidth: 4`, `ColumnLimit: 120`, `BreakBeforeBraces: Linux`, `PointerBindsToType: false`, and spaces-only indentation. Format the codebase with:
  ```sh
  find src tests -type f \( -name "*.h" -o -name "*.m" \) -print0 | xargs -0 clang-format -i -style=file
  ```
- **Static Analysis (`.clang-tidy`):** Configured with `clang-diagnostic-*`, `llvm-*`, `misc-*`, and `readability-identifier-naming` checks.

---

## Roadmap & Remaining Work (~30%)

- [ ] **Data-Driven Levels:** Parse world layouts, platform placement, mystery blocks, enemy spawns, and story cutscenes from `resources/GameContents.plist` into `GameLevel` instead of the procedural generator in `GameScene.m`.
- [ ] **Enemy AI & Combat:** Implement patrol movement, ranged attacks, and enemy projectile collisions in `Enemy.m` (`action`, `move`, `attack`, `moveAndAttack`, `jump`).
- [ ] **Store & In-App Purchases:** Wire up coin spending and `StoreKit` product fetching/purchasing in `StoreViewController.m`, and connect the Store button in `InterruptGameMenuVC.m`.
- [ ] **Help & Settings Content:** Add controls/gameplay instructions to `HelpMenuVC.m` and wire audio/control preferences in `SettingsMenuVC.m` to `PlayerSettings`.
- [ ] **Level & World Completion Flows:** Implement `InterruptedGameLevelCompleted` and `InterruptedGameWorldCompleted` views in `InterruptGameMenuVC.m`.
- [ ] **Dedicated iPad Layouts:** Customize spacing and HUD scaling for iPad aspect ratios (currently sharing the dynamically scaled phone layout).
- [ ] **Optional Swift Migration:** Incrementally adopt Swift (`rules_swift`) alongside Objective-C if active feature development resumes.
