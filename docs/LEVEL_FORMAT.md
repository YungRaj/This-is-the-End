# Level Format Specification (`.level`)

*This is the End* uses a compact, memory-efficient **object-stream level format** directly inspired by **Super Mario World (1990, SNES)**.

---

## Historical Inspiration: Super Mario World (SNES)

On the Super Nintendo (512 KB ROM, 128 KB WRAM, 64 KB VRAM, 3.58 MHz 65C816 CPU), storing a raw uncompressed 2D tile array for every level would have exhausted ROM space almost immediately. Instead, Nintendo used three core techniques that we mirror here:

1. **Level Header + Object Stream (Layer 1):**
   - A compact header specifies the level's dimensions (in 16-tile screens), background set, and platform tileset.
   - Terrain, platforms, blocks, and coins are encoded as **run-length object commands** `(col, row, type, length)`. Empty air tiles take **0 bytes** on disk.
   - A full 64-tile-wide level fits in **< 600 bytes** on disk.
2. **Flat 1-Byte Tile Map in RAM (`ContiguousArray<UInt8>`):**
   - At level load time, the object stream is rasterized into a contiguous row-major `UInt8` grid (`width * height` bytes — typically **768 bytes to 2 KB** in RAM).
   - Wall, floor, and ledge queries for physics and Enemy AI run in **`O(1)`** via a single array index (`grid[row * width + col]`), with zero allocations and zero raycasts.
3. **`X`-Sorted Sprite List + Camera-Window Streaming:**
   - Enemies are stored separately in an `x`-sorted spawn table.
   - As the camera scrolls, a single streaming cursor spawns enemies only when they enter the active window (`cameraX ± 1.5 * screenWidth`), keeping active SpriteKit node counts and CPU work **`O(1)`** regardless of level length.
   - Backgrounds use a **3-panel ring buffer** that wraps forward/backward as the camera moves, instead of allocating dozens of full-screen sprites up front.

---

## File Naming & Location

Level files live in `resources/levels/` and follow the naming convention:

```text
resources/levels/w<world>_l<level>.level
```

Examples:
- `resources/levels/w1_l1.level` — World 1, Level 1
- `resources/levels/w1_l2.level` — World 1, Level 2
- `resources/levels/w1_l3.level` — World 1, Level 3

Bazel bundles all `resources/levels/*.level` files automatically via `glob(["resources/levels/*.level"])` in `BUILD.bazel`.

---

## Coordinate System

- Coordinates are expressed in **integer tile units `(col, row)`**:
  - `col = 0` is the left edge of the level (`0 <= col < widthInTiles`).
  - `row = 0` is the ground baseline (`0 <= row < heightInTiles`, increasing upward).
- At runtime, `GameScene` maps tile units proportionally to the device viewport (`tileWidth = screenWidth / 6`, `tileHeight = screenHeight / 16`), so every level plays identically across iPhone and iPad screen sizes.

---

## Grammar & Directives

Files are UTF-8 plain text. Blank lines and lines beginning with `#` are ignored. Tokens are whitespace-separated.

### 1. Header (`HEADER`) — Required (1 per file)
```text
HEADER <world> <level> <screens> <height> <backgroundSet> <platformTile>
```
| Field | Type | Description |
| :--- | :--- | :--- |
| `world` | `Int` | 1-based world index (e.g., `1`–`7`). |
| `level` | `Int` | 1-based level index within the world. |
| `screens` | `Int` | Level length in SNES-style screens (`widthInTiles = screens * 16`). |
| `height` | `Int` | Level height in tiles (typically `12`). |
| `backgroundSet` | `String` | 3-panel background prefix (e.g., `background1` → `background1-1/2/3.png`). |
| `platformTile` | `String` | Platform texture name (e.g., `platform1`). |

### 2. Player Spawn (`SPAWN`) — Required
```text
SPAWN <col> <row>
```
Places Storm Six at `(col, row)` when the level begins.

### 3. Level Exit Goal (`GOAL`) — Required
```text
GOAL <col> <row>
```
Places the animated exit portal at `(col, row)`. Touching the portal completes the level (or world).

### 3b. Stage Title (`T`) — Optional
```text
T <stage title>
```
Sets the arcade stage title shown in the intro title card (e.g. `T NEON OUTSKIRTS`).

### 3c. Crumbling / Falling Bridge (`F`) — Optional
```text
F <col> <row> [length]
```
Places `length` crumbling bridge segments starting at `(col, row)` that shake when stepped on, drop away after `0.45s`, and reform `3.5s` later.

### 3d. Sloped Ramp / Incline / Decline (`S`) — Optional
```text
S <col> <startRow> <endRow> <length>
```
Creates a smooth sloped terrain polygon spanning `length` tiles from column `col`, ramping linearly from the top of `startRow` to the top of `endRow`. Use `endRow > startRow` for an incline and `endRow < startRow` for a decline. Storm Six climbs smoothly at full speed, hugs declines without bouncing, and stands still without sliding.

### 3e. Stepped Staircase (`ST`) — Optional
```text
ST <col> <startRow> <stepCount> <stepDeltaRow> [treadWidth=1]
```
Generates `stepCount` contiguous terraced steps starting at `(col, startRow)`, advancing right by `treadWidth` tiles and shifting vertically by `stepDeltaRow` rows per step (`+1` ascending stairs, `-1` descending stairs), complete with solid architectural risers.

### 4. Platform Run (`P`)
```text
P <col> <row> <length>
```
Places `length` contiguous solid platform tiles starting at `(col, row)` extending right (`col ..< col + length`), and marks each cell `TileKind.platform` (`1`) in the `UInt8` collision grid.

### 5. Block Run (`B`)
```text
B <col> <row> <type> [length=1]
```
Places `length` contiguous interactive blocks starting at `(col, row)` extending right.
Supported `<type>` values:
- `mystery` → `TileKind.mysteryBlock` (`2`) — spawns a randomized collectible when hit from underneath.
- `wood` → `TileKind.woodBlock` (`3`) — solid wooden block.
- `metal` → `TileKind.metalBlock` (`4`) — solid reinforced metal block.
- `coins` → `TileKind.coinBlock` (`5`) — coin block that awards coins when hit from underneath.

### 6. Coin Run (`C`)
```text
C <col> <row> [length=1]
```
Places `length` collectible animated coins starting at `(col, row)` extending right. Coins do not mark tiles solid in the collision grid.

### 7. Moving Platform (`M`)
```text
M <col> <row> <length> <dxTiles> <dyTiles> <periodSec>
```
Spawns a cyan-trimmed hover platform of width `<length>` tiles at `(col, row)` that oscillates smoothly by `(<dxTiles>, <dyTiles>)` with round-trip duration `<periodSec>` seconds.

Motion is deterministic, like the sine-table platforms in SNES games: at gameplay time `t` the platform sits at `origin + travel * (1 - cos(2πt / period)) / 2`, so it eases in and out at both turning points and its position at any future moment is known exactly. Riders are carried along, and the player can jump from a platform at any time (including off a rising lift).

**Design rules for fair ferries:**
- Always put a **solid `P` pier** (at least 2 tiles) before a ferry. Never make the player wait for a ferry while standing on a crumbling `F` bridge.
- A 1-tile gap between a pier and a ferry's closest point makes a timed jump. A ferry that docks flush lets the player simply walk on.
- Never place a `J` jump pad just before the `GOAL` portal. The launch carries the player over the portal.

### 8. Floor Hazard / Laser Spikes (`H`)
```text
H <col> <row> [length=1]
```
Places `<length>` neon-red energy spike hazards at `(col, row)`. Touching a hazard deals 25 HP damage with knockback and invulnerability frames.

### 9. Mid-Level Checkpoint (`CHECKPOINT`)
```text
CHECKPOINT <col> <row>
```
Places a checkpoint beacon at `(col, row)`. Passing it lights the beacon green and updates the respawn point when Storm Six loses a life.

### 10. Jump Pad / Boost Spring (`J`)
```text
J <col> <row>
```
Places a neon-green boost spring at `(col, row)` that launches Storm Six upward to reach high rooftop bonus routes and elevated combat platforms.

### 11. Boss Encounter (`BOSS`)
```text
BOSS <col> <row>
```
Spawns **Villain V (`bossV`)** at `(col, row)` with world-scaled HP (`+30%` per world), a `+1000` score reward, enraged Phase 2 at 50% HP (and **Final Form** at 25% HP in World 7), and a world-specific attack rotation:
- **World 1:** Missile salvos
- **World 2:** Salvos + ground-pound leap with left/right shockwaves
- **World 3:** Salvos + angled spread shots
- **World 4:** Spread shots + minion summons + salvos
- **World 5:** Shockwave leaps + spread shots + salvos
- **World 6:** High-speed dash charges + spread shots + minion summons
- **World 7 (Final Showdown):** Full rotation of all five moves (`salvo`, `leap`, `spread`, `dash`, `summon`)

### 12. Enemy Spawn (`E`)
```text
E <col> <row> <kind>
```
Registers an enemy spawn entry at `(col, row)`. The parser automatically sorts all `E` entries by ascending `col` to match SMW's `x`-sorted sprite table.
Supported `<kind>` values:
- `taserBot` — Medium-speed patrol bot that fires fast electric bolts.
- `missileBot` — Heavy slow patrol bot with a 5-frame firing telegraph and explosive missiles.
- `alienA` — Fast alien patrol enemy firing plasma projectiles.

World-themed enemies (place each only in its own world so the cast matches the setting):

| World | Kind | Behavior |
| :--- | :--- | :--- |
| 1 — Neon City | `securityDrone` | Police drone. Takes off from its marker, hovers on a sine wave, flashes red, then dive-bombs Storm Six when he passes underneath. Flies through terrain. 1 HP. |
| 1 — Neon City | `sentryTurret` | Stationary rooftop gun. Telegraphs, then fires a 3-shot burst along its line of sight. Armored: 4 HP, and a stomp only deals 1 damage. |
| 1 — Neon City | `riotEnforcer` | Mounted cyberpunk riot-shield knight riding an armored robotic warhorse, galloping forward and firing stun-lance bolts. Armored (4 HP, high knockback resistance). |
| 2 — Frozen Peaks | `frostYeti` | Crouches, then leaps at the player in big arcs (small hops when idle). Never hops into a pit. 3 HP. |
| 2 — Frozen Peaks | `iceCrawler` | Slow icicle-shelled crawler that charges when close. **Spiked: stomping it hurts the player**, so it must be shot. 3 HP. |
| 2 — Frozen Peaks | `cryoSniper` | Snow-camo arctic marksman turret firing fast 2-shot icy bursts down long ledges (7.5-tile range). 3 HP. |
| 3 — Desert | `desertVulture` | Same dive-bomb pattern as the drone, but faster and tougher (2 HP). |
| 3 — Desert | `sandWorm` | Hides as an intangible sand mound (can't be hit or touched). When the player is within ~2 tiles it rumbles, erupts (damaging and shootable) for ~1.3 s, then burrows again. 3 HP. |
| 3 — Desert | `duneScorpion` | Armored desert scorpion with an arched plasma-stinger tail. **Spiked: cannot be stomped**, patrols and fires plasma bolts. 3 HP. |
| 3 — Desert | `angrySun` | High-altitude desert sky-stalker (inspired by Mario's Angry Sun). Tracks overhead, spins/flashes as a telegraph, then sweeps down in a fiery parabolic U-arc. **Spiked: cannot be stomped** — dodge or shoot it down. 3 HP. |
| 4 — Forest Outpost | `camoSniper` | Stationary sniper behind sandbags with long range (8.5 tiles) and fast, high-damage shots. 2 HP. |
| 4 — Forest Outpost | `giantHornet` | Fast mutant hornet that buzzes overhead and dive-bombs stinger-first. 2 HP. |
| 4 — Forest Outpost | `sporeStalker` | Bioluminescent carnivorous jungle plant turret spitting 2-shot toxic spore bursts. **Spiked: cannot be stomped**. 3 HP. |
| 5 — Mars Colony | `magmaCrawler` | Molten, magma-spiked crawler that charges fast. **Spiked: stomping it hurts the player**, so it must be shot. 4 HP. |
| 5 — Mars Colony | `miningMech` | Heavy drill-armed walker that fires missiles and resists knockback. Armored (5 HP; stomps deal 1 damage). |
| 5 — Mars Colony | `lavaBat` | Molten-veined volcanic cavern bat that swoops overhead and dive-bombs. 2 HP. |
| 6 — Orbital Station | `cyborgTrooper` | Armored trooper that patrols, chases, and fires 2-shot plasma bursts. 3 HP. |
| 6 — Orbital Station | `sentinelOrb` | Floating security orb that charges its laser eye and dive-rams the player. 2 HP. |
| 6 — Orbital Station | `bioBrute` | Hulking cyber-mutant juggernaut with glowing mutagen tanks that leaps toward Storm Six in crushing arcs. Armored (4 HP). |
| 7 — The Moon | `lunarHopper` | Lanky moon alien that bounds in huge low-gravity arcs. 2 HP. |
| 7 — The Moon | `craterWorm` | Armored lunar burrower that erupts out of moon dust. Armored (4 HP). |
| 7 — The Moon | `astroMecha` | Heavy NASA-styled bipedal lunar plasma walker mech firing 2-shot plasma bursts. Armored (4 HP, high knockback resistance). |
| 7 — The Moon | `angryMoon` | High-altitude lunar crescent stalker (inspired by Super Mario World's Moon). Tracks overhead, charges with cyan starlight, then sweeps down in a blistering parabolic U-arc. **Spiked: cannot be stomped**. 3 HP. |

Enemy sprites are sized from their art's true aspect ratio (`EnemySpec.heightScreenFraction` sets the height), so artwork is never squashed or stretched. Flyers use their `E` row as a takeoff marker, so the row still needs a solid floor beneath it. World 7 automatically runs at `0.72×` lunar gravity.

---

## Runtime `UInt8` Tile Grid Encoding

In RAM (`src/models/GameLevel.swift`), `TileGrid` stores `ContiguousArray<UInt8>` in row-major order:

```text
index = row * width + col
```

| Byte Value | `TileKind` Case | Solid? |
| :---: | :--- | :---: |
| `0` | `.empty` | No |
| `1` | `.platform` | Yes |
| `2` | `.mysteryBlock` | Yes |
| `3` | `.woodBlock` | Yes |
| `4` | `.metalBlock` | Yes |
| `5` | `.coinBlock` | Yes |

### Example Level (`w1_l1.level`)

```text
# World 1, Level 1 — City Outskirts
HEADER 1 1 4 12 background1 platform1
SPAWN 1 2
GOAL 60 2

# Ground segments with platforming gaps
P 0 0 12
P 14 0 10
P 26 0 14
P 42 0 22

# Elevated ledges
P 16 3 4
P 30 3 5

# Interactive blocks
B 5 4 mystery 1
B 17 7 mystery 2
B 31 7 metal 3
B 47 4 coins 2

# Coin arcs over gaps
C 12 3 2
C 24 3 2

# Enemies (streamed by camera window)
E 8 1 taserBot
E 19 1 missileBot
E 32 4 alienA
E 48 1 taserBot
E 54 1 missileBot
```
