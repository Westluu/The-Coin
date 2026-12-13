# Counterfeit Coin Workshop: Rewrite Plan

Dec 12, 2026 · @West

Companion to the [Game Design Scope](game-design-scope.md) and the [Development Plan](development-plan.md). The plan always said prototype code is thrown away and the real game starts as a fresh project. This is that fresh start: what the prototypes taught us, what carries over, and how the new project is laid out.

## What the prototypes taught us

Six builds, Dec 4 to 12, 2026. Only one finding comes from a playtest by a person (Q3). The rest were built and checked with scripted self-playing runs, so they are well-tested ideas, not proven fun.

| Prototype | What it settled |
|---|---|
| [1. Smash and sweep](../prototypes/01-smash-sweep/) | The smash juice that matters: hit-stop, squash and stretch, white flash and cracks, screen shake, a burst of scrap, sound on every hit. Each can be switched off to compare. A slow test robot vacuum shows the sweeping chore it should relieve. |
| [2. Mint machine](../prototypes/02-mint-machine/) | **Stamp timing isn't fun (Q3, playtested Dec 5):** stamping is automatic. One machine melts and stamps. Batches start when the hopper is full, or early with a tap. |
| [3. Triage](../prototypes/03-triage/) | Every bot goes for Bubbles' tank. 3 hearts in half-heart steps (a rusted bot's tap is half). Paid repairs; cracks never mend on their own. **Bots arrive asleep inside junk you order,** not in timed waves, so you choose when danger comes. A free rusted heap that recharges is the safety net. Every attack has a red warning first. The broom is on the right mouse button: the left button only smashes. |
| [Art pass](../prototypes/art-pass/) | Upgrades on signposts beside what they upgrade, with no shop screen. The hopper has a limit. Shiny junk and combos make smashing pay. A goal (the aquarium) and a boss fight where you steer Bubbles in time with the music. Self-play pacing: first upgrade in the first minute, the robot vacuum at about 5 minutes. A visible crook was tried and cut. **The pixel-art look was dropped.** |
| [Low-poly 3D](../prototypes/lowpoly-3d/) | **The look: bright low-poly 3D** from free CC0 Kenney packs, with Bubbles, the glove and the bots built in code. A floating glove (no arm) keeps the yard visible. The user's verdict (Dec 12): "a much better direction". |

### Lessons for how we build

- **Scripted self-play runs pay for themselves.** Every prototype since the art pass can play itself for N seconds, print a summary and save screenshots. That caught bugs and checked pacing without a person. Build it into the new project from the start, not bolted on.
- **One table of numbers per system.** The art pass's `UPGRADES` table and Prototype 3's `ORDERS` table made tuning easy. In the new project these become data files (Godot Resources).
- **Tuning toggles are worth keeping** (hit-stop, shake, flash on and off) as a debug menu, not as single-letter keys scattered through the code.
- **Per-pack scale differs in Kenney models** (a survival-kit barrel is 0.34 tall, a platformer-kit barrel 0.48). Set each model's size in one place.
- **Hero characters are built, not downloaded.** Kenney's fish was too small and plain to be Bubbles; a goldfish made of a dozen simple shapes with big eyes reads much better. The same goes for the glove and the bots.
- **Readable from the camera beats detailed.** The bots were made 1.5 to 2 times bigger before they read at gameplay distance; the glove lost its arm because the arm hid the yard.
- **Glass and water need explicit draw order** (`render_priority`), and the water surface must be see-through or it hides the fish from a high camera.
- **macOS doesn't draw covered windows,** so scripted runs that take screenshots must keep their window on top and must time out instead of waiting forever.
- **Prototype code grew fast and tangled:** the art pass's `main.gd` reached 717 lines and `boss_fight.gd` 1,155. The new project splits systems into small scenes that talk through signals.

## What carries over, and what doesn't

**Carries over (copied in, then owned by the new project):**

- The design decisions above, and the numbers: order prices and contents, wake times, repair cost, hearts, every upgrade's price, growth and levels, machine timings, boss tuning. Start from the art pass's tables; they are the tested baseline.
- Free assets, with their licences: the Kenney model packs (trimmed to what's used), the CC0 sound effects and the CC0 music.
- The look's recipe from the low-poly prototype: the camera angle, the lighting and environment settings, the flat-shading shader, the ground shader, and how Bubbles, the glove and the bots are built.

**Doesn't carry over:**

- Any prototype script as-is. Code is rewritten clean; the prototypes stay in `prototypes/` as reference and for playtests.
- The pixel art, its pipeline and the Higgsfield-generated sprites.
- The separate mint-room screen and camera slide, until we decide how the machine is loaded (see open decisions).

## The new project

**Engine:** Godot 4.7, Forward+ on desktop, the Mobile renderer for phones. GDScript with static types everywhere.

**Where:** a new Godot project in `game/` at the repo root. The prototypes stay where they are.

### Folder layout

**Replaced (Dec 13, 2026)** by [architecture.md, section 8.9](architecture.md#89-folder-layout): code is now grouped by feature. The systems, their ownership and the game flow are designed in [architecture.md](architecture.md).

```
game/
  project.godot
  main.tscn                  # boots the workshop
  autoload/                  # global services (kept few)
    events.gd                # signal bus for cross-system events
    economy.gd               # coins, cash, prices; the only place money changes
    save.gd                  # save and load
    sfx.gd, music.gd         # sound
    debug.gd                 # debug menu, tuning toggles, test keys
  data/                      # numbers as Resources (.tres), edited in the inspector
    junk/  bots/  orders/  upgrades/  metals/  machine.tres  bowl.tres
  world/                     # the workshop scene and its scenery
  actors/                    # bowl/Bubbles, glove, bots, junk, scrap, coins
  systems/                   # orders, spawning, sweeping, mint machine, upgrades, boss
  ui/                        # HUD, upgrade panels, messages, pause
  art/
    models/<pack>/           # Kenney GLBs used, with each pack's licence
    shaders/                 # flat, ground, water, glass, flash
    materials/
  audio/  sfx/  music/
  tests/
    selfplay/                # scripted runs: the auto-player, scenarios, screenshots
    unit/                    # quick logic tests run headless
```

### How the pieces talk

- **Scenes own their behaviour;** systems coordinate. A bot knows how to roll, sleep, wake and be smashed; the spawning system decides when bots appear.
- **Signals up, calls down.** Children emit signals; parents call methods on children. Things far apart use the `events` bus (`junk_broken`, `scrap_into_machine`, `coins_minted`, `bowl_hit`), so the HUD, sound and camera shake listen without being wired to every actor.
- **Money goes through `economy` only.** Nothing else adds or spends coins or cash, so saving and balancing have one place to look.
- **Data, not constants.** Every junk kind, bot kind, order, upgrade and metal is a Resource in `data/`. Adding a junk kind means adding a file, not editing code.
- **Input is abstracted.** One `pointer` layer turns mouse or touch into the same actions (aim, smash, sweep, grab), so phone support is a mapping, not a rewrite. Boss-fight steering goes through it too.
- **Pooling** for scrap, coins, debris and particles from the start: there will be hundreds of each.
- **Scrap is moved by our own code,** not physics bodies, so the broom can push hundreds of pieces exactly. Flying debris that is only for show can use physics.
- **Big numbers:** decide in milestone 1 whether plain floats are enough for the money (they reach about 10^308) or a mantissa-and-exponent type is needed. Wrap money in one type either way, so it can change later.

### Testing from day one

- **Self-play scenarios** in `tests/selfplay/`: an auto-player that orders, smashes, sweeps and buys, run with `godot -- --selfplay=<scenario> --seconds=N`. Each prints a summary (coins minted, upgrades bought and when, hits taken) and can save screenshots. It replaces the prototypes' environment-variable hacks.
- **Headless logic tests** for the economy, upgrade prices, order contents and save/load.
- **A pacing report** from a long self-play run, compared against the spreadsheet targets.

## Milestones

Each ends with something playable and a self-play run that passes.

| # | Milestone | Playable result |
|---|---|---|
| 0 | Skeleton (done Dec 12) | The workshop scene with the low-poly look (camera, light, yard, bowl with Bubbles, the glove), autoloads, data folders, debug menu, self-play runner |
| 1 | Smash | Orders drop junk; the mallet smashes junk with full juice; scrap bursts out; coins and the economy exist |
| 2 | Mint loop | Sweeping with the broom, loading the machine, melting and stamping, coins to the counter. One full loop |
| 3 | Triage | Sleeping bots in orders, three bot kinds with warnings, bowl hearts and cracks, repairs, game over and retry |
| 4 | Upgrades | Signposts and panels, all upgrades from data, the robot vacuum, save and load |
| 5 | Goal and boss | The aquarium goal and The Compactor in 3D, with music sync |
| 6 | Rough 10-minute slice | Polish pass, one casino game (Prototype 4), playtest with strangers (development plan step 3) |

The casino (Q9 and Q10) and phone play (Q11) are still untested by any prototype. Prototype 4 (coin pusher) can be built inside the new project as an isolated scene during milestone 5 or 6. Phone play gets its first real check once milestone 3 runs.

## Decisions (Dec 12, 2026)

- **Loading the machine: a conveyor.** Scrap is swept onto a conveyor that runs into the mint machine. No separate mint-room screen, no net. The net can come back later as an experiment if the conveyor feels too easy.
- **Boss fights: keep steering Bubbles with WASD** and a dash. Phone controls (a virtual stick or drag steering) are worked out later.
- **The project lives in `game/`** at the repo root.

Still open:

- **Fixed camera or a little camera movement:** the prototype's camera is fixed. Zoom for big moments is in the design; panning to the mint room isn't needed now that it shares the view.
