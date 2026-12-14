# Plan: milestones 1 and 2

Dec 13, 2026 · @West

The task list for the first two milestones of the real game, built fresh in `game/` from [architecture.md](architecture.md). Milestone 1 ends when you can order junk, smash it with full juice and watch scrap burst out, with both currencies in place. Milestone 2 ends with one full loop: sweep scrap onto the conveyor, the machine melts and stamps coins, the fence turns them into cash, and the cash buys the next order.

## How to read this plan

- **Each step is one commit on `main`.** It changes one thing and has its own evidence. Do the steps in order, and don't start a step until the one before it passes.
- **Verified means every box is checked.** Unit tests alone don't count. Each step has a **live** check that drives the real game through self-play with a pass condition. It also has a **perf** check, or says why it doesn't need one.
- **Review gates.** A step marked (review) changes what you see or how the game feels. It waits for you to play it and approve before the next step starts.
- **Commands.** Tests run with these:

```sh
godot --headless --path game -s tests/unit/run_tests.gd        # unit tests
godot --path game -- --selfplay=<scenario> [--seed=N] [--shots=DIR] [--speed=N]
godot --headless --path game -s tools/validate_data.gd          # data rules
```

## Steps and dependencies

| Step | Name | Depends on | Review gate |
|---|---|---|---|
| 1.1 | Fresh project, assets carried over | none | |
| 1.2 | Stats, prices, money and the catalog | 1.1 | |
| 1.3 | Run state, wallet and stats | 1.2 | |
| 1.4 | Game, Flow, Run and the basement | 1.3 | Yes |
| 1.5 | Controls and the glove | 1.4 | Yes |
| 1.6 | Junk, the yard and smashing | 1.5 | |
| 1.7 | Orders and the gate signpost | 1.6 | Yes |
| 1.8 | Scrap field: bursts | 1.6 | |
| 1.9 | Juice | 1.6, 1.8 | Yes |
| 1.10 | HUD and cheats | 1.7 | |
| 2.1 | The broom | 1.8 | Yes |
| 2.2 | The conveyor | 2.1 | |
| 2.3 | The mint machine | 2.2 | |
| 2.4 | The machine's look and the coin pile | 2.3, 1.9 | Yes |
| 2.5 | The fence | 2.3, 1.10 | |
| 2.6 | The auto-player and the full loop | 2.5, 1.7 | Playtest |

The steps form one chain with two short side branches: 1.7 and 1.10 sit beside 1.8 and 1.9. A solo build goes straight down the table.

Not in these milestones: bots and the tank's hearts (milestone 3), upgrades, signposts for stations and saving (milestone 4), the boss (milestone 5) and the casino (milestone 6). Bubbles and the tank appear as scenery only. `Flow` has every state from the start, but only Title, Arriving and Playing are reached.

---

## Milestone 1: smash

### 1.1 Fresh project, assets carried over

- [x] **Depends on:** nothing.
- [x] **Files:** move `game/` to `prototypes/06-skeleton/` as reference. New `game/project.godot`, `game/main.tscn`, `game/art/`, `game/audio/`, `game/tests/unit/run_tests.gd`, `game/tests/selfplay/{runner,scenario}.gd`, `game/tests/selfplay/scenarios/boot.gd`, `game/.gitignore`.
- [x] **The change:** an empty Godot 4.7 project with the folder layout of architecture section 8.9. It has:
  - the physics tick at 60, and typed-declaration warnings turned into errors;
  - the Kenney models, shaders, environment, sound and music copied in with their licences;
  - the unit test runner and the self-play runner, ported from the skeleton. The runner gains `--seed` and `--speed`.
- [x] **What you see:** a grey window that opens and closes.
- [x] **Unit:** the runner exits 0 with "0 tests".
- [x] **Live:** `--selfplay=boot` prints `SELFPLAY PASS` and exits 0. A scenario named `fail_on_purpose`, run once by hand, exits 1. That proves a failure is reported.
- [x] **Perf:** not applicable. Nothing runs yet.
- **Done Dec 13, 2026.** Evidence: unit runner `0 passed, 0 failed`, exit 0. `boot` passes with 121 ticks at speed 1, 4 and 8. `fail_on_purpose` exits 1. A 16-second run takes 2.5 s at speed 8. Found on the way: `Engine.time_scale` alone lengthens each tick, so `--speed` also raises the tick rate, and the runner fails any run with a tick that isn't 1/60 s.

### 1.2 Stats, prices, money and the catalog

- [x] **Depends on:** 1.1.
- [x] **Files:** `run/stat.gd`, `run/stat_effect.gd`, `run/stats.gd` (the pure compute function), `run/price.gd`, `run/money.gd`, `autoload/catalog.gd`, `features/scrap/metal_def.gd`, `features/upgrades/upgrade_def.gd`, `data/stats.tres`, `data/metals/tin.tres`, `tools/validate_data.gd`, `tests/unit/test_stats.gd`, `tests/unit/test_money.gd`, `tests/unit/test_validate.gd`.
- [x] **The change:** the definition types and the rules that check them (architecture 6.1, 8.2, 8.3 and 8.5). `Stats.compute(base, levels, upgrades, decorations)` is a pure function. `Catalog` loads `data/` by id. The validator reports duplicate ids, unknown stats, negative prices and growth below 1.
- [x] **What you see:** nothing new on screen.
- [x] **Unit:**
  - ADD and MULTIPLY effects at levels 0, 1 and 5 give the values worked out by hand.
  - `price at level n = amount × growth ^ n`.
  - `Money.format` gives `999`, `1,234`, `12.3K`, `4.56M`, `1.23T` and `1.00aa`.
  - The validator fails on a fixture folder with a duplicate id and passes on `data/`.
- [x] **Live:** `--selfplay=boot` still passes, and `Catalog` reports at least 1 metal.
- [x] **Perf:** not applicable. This runs once at startup.
- **Done Dec 13, 2026.** Evidence: unit runner `10 passed, 0 failed`. `validate_data.gd` reports `0 problems` on `data/`. `boot` passes at speed 1 and 8 with `1 metals`. A copied `tin.tres` makes `boot` fail with the duplicate id. Additions:
  - `run/stat_bases.gd` is the type of `data/stats.tres`.
  - `UpgradeDef.station` waits for `StationDef` in milestone 4.
  - The unit runner fails a test that makes no checks, because a script error stops a test without failing it.
  - Self-play fails when `Catalog` found data problems.

### 1.3 Run state, wallet and stats

- [x] **Depends on:** 1.2.
- [x] **Files:** `run/run_state.gd`, `run/profile_state.gd`, `run/wallet.gd`, `run/stats.gd` (gains the values held for one run and the `changed` signal), `tests/unit/test_wallet.gd`, `tests/unit/test_state_dict.gd`.
- [x] **The change:** plain-data state with `to_dict()` and `from_dict()`. `from_dict` clamps numbers and drops unknown ids. `Wallet` with `can_afford`, `spend`, `add` and `lose_coin_pile` (architecture 7.4).
- [x] **What you see:** nothing new on screen.
- [x] **Unit:**
  - `spend` refuses when you can't afford it and changes nothing.
  - A price in coins never takes cash.
  - `lose_coin_pile` leaves cash unchanged.
  - `from_dict(to_dict(state))` equals `state`.
  - An unknown upgrade id in a dictionary is dropped with a warning.
- [x] **Live:** not applicable. Logic only, and no scene uses it yet. The first live use is 1.4.
- [x] **Perf:** not applicable.
- **Done Dec 13, 2026.** Evidence: unit runner `21 passed, 0 failed`, with no leaks at exit. Removing the affordability check from `spend` fails 2 wallet tests. `boot` still passes. Additions:
  - `run/parse.gd` reads untrusted dictionaries. A wrong type falls back to a default, and numbers are finite and clamped.
  - `RunState` holds the whole run part of the save shape in architecture 8.4, except `orders.ready_at`, which waits for `OrderDef` in 1.7. The seed field is `rng_seed`, because `seed` shadows a GDScript function.
  - `ProfileState` keeps decoration ids as written until `DecorationDef` exists in milestone 4.
  - `Catalog.load_data(folder)` lets tests load a fixture folder.
  - `Wallet` emits its own `changed` signal. The `money_changed` event comes with `Events` in 1.4.
  - Unit suites get `after_all()` to free the Nodes they make.

### 1.4 Game, Flow, Run and the basement (review)

- [x] **Depends on:** 1.3.
- [x] **Files:** `game.gd`, `flow.gd`, `run/run.gd`, `locations/location_def.gd`, `locations/basement/basement.tscn`, `data/locations/basement.tres`, `data/locations.tres`, `features/tank/{tank.gd,tank.tscn,bubbles.gd}` (look only), `presentation/camera_rig.gd`, `autoload/events.gd`, `tests/unit/test_flow.gd`, `tests/selfplay/scenarios/boot.gd`.
- [x] **The change:**
  - `Game` builds a `RunState` for the basement and starts a `Run`.
  - `Flow` goes from Title to Arriving to Playing. Debug builds skip Title when `--selfplay` is set.
  - The basement scene has the yard scenery from the skeleton's `yard.tscn`, the camera, the light and the tank with Bubbles swimming.
  - `Flow` has the full table of what each state allows (architecture 7.2).
- [x] **What you see:** the workshop in the low-poly look, with Bubbles swimming.
- [x] **Unit:**
  - Every move in the diagram is accepted.
  - A move not in the diagram, such as Title to BossFight, is refused.
  - `allows(ORDER)` is true only in Playing.
- [x] **Live:** `--selfplay=boot --shots=/tmp/m1` reaches Playing within 3 seconds and saves one screenshot. The pass condition is `Flow.state == PLAYING` and the `Run` node exists.
- [x] **Perf:** the frame time with the empty workshop, measured over 5 seconds in the `boot` scenario, is printed as the **baseline** for later steps. Fail if the 95th percentile is over 8 ms on this Mac.
- [x] **Review:** compare the screenshot with `prototypes/lowpoly-3d`.
- **Done Dec 13, 2026, approved in review.** Evidence:
  - Unit runner: `27 passed, 0 failed`.
  - `boot` passes and reaches Playing at 1.53 s at speed 1 and at speed 8.
  - The screenshot matches the prototype's scenery, camera and light.
  - **Baseline frame cost** on the M4 Mac with the empty workshop: median 1.20 ms, p95 1.43 ms.

  Found on the way:
  - macOS keeps vsync on at the driver, so the time between frames always reads 16.7 ms. Self-play now measures each frame's CPU work instead: game code up to drawing, plus the renderer's CPU time. Metal reports no GPU time. A test node burning 5 ms a frame reads 5.17 ms.
  - The run started a frame before the scenario's clock, so the two clocks were out by a different number of ticks at each speed. `Game` now starts the run on `SelfPlay.started`.
  - A scenario that didn't compile left the game running forever. The runner now exits 1.
  - `Flow` and `Wallet` send their own signals, and their owners (`Game`, `Run`) forward them to `Events`. That keeps both testable headless, where autoloads don't exist.
  - `Flow.go` reports a move not in the diagram with `push_error` and returns false, instead of asserting.
  - Added files:
    - `locations/location_list.gd` is the type of `data/locations.tres`.
    - `ui/title.tscn` holds the New game button.
    - `presentation/shapes.gd` and `presentation/models.gd` are ported from the skeleton.

### 1.5 Controls and the glove (review)

- [x] **Depends on:** 1.4.
- [x] **Files:** `autoload/controls.gd`, `features/glove/glove.gd`, `features/junk/smash.gd` (`resolve` returns 0 for now), `run/run.gd`, `tests/selfplay/scenarios/swing.gd`.
- [x] **The change:**
  - `Controls` is ported from the skeleton. It turns the pointer on and off by what `Flow` allows.
  - The glove sends `swung(at)`, and `Run` calls `smash.resolve(at)`.
  - The skeleton's `Events.slammed` is not carried over.
- [x] **What you see:** the glove follows the mouse, and a left click swings the mallet.
- [x] **Live:** `--selfplay=swing` presses `smash` 5 times through `Input.action_press`, more than one swing apart. The pass condition is exactly 5 calls to `resolve`, each at the scripted aim point to within 0.1. Pressing again during a swing adds no call.
- [x] **Perf:** not applicable. The glove is one node.
- [x] **Review:** the swing feels the same as in the skeleton.
- **Done Dec 13, 2026, approved in review after the glove model.** Evidence:
  - `swing` passes at speed 1 and 8 with 5 swings resolved from 10 presses, each at its aim point.
  - With the swing guard removed, `swing` fails with 10 resolves. The scenario's extra press comes 0.1 s into each swing: after the impact and before a new swing may start. A press at 0.05 s couldn't catch it, because it only restarted a swing that hadn't landed yet.
  - `boot` and the unit tests still pass.

  Notes:
  - The glove polls `smash` on the fixed tick. `Input.action_press` sends no input event, so polling gives self-play and a player the same path.
  - The hit lands at the aim point under the ring, not at the glove, which lags behind the pointer.
  - `Game` sets `Controls.mapping` from `Flow.allows`.
  - `MALLET_REACH` starts at 0.95, the skeleton's reach.
  - There is no whoosh sound yet. `Sfx` arrives with juice in 1.9.
  - **First review, Dec 13, 2026:** the glove and mallet were built from primitive shapes in code and looked wrong. They are now one model, `art/models/glove/glove_mallet.glb`.
    - The model is made in Blender by `art_src/glove/build_glove_mallet.py`, which also saves an editable `glove_mallet.blend`.
    - It is posed after `prototypes/art-pass/art_src/mallet.png`: a barrel head with riveted iron bands, and a white four-fingered fist with a red cuff.
    - Its origin is the grip, so the game only moves and rotates it.
    - No free CC0 cartoon glove matched the reference. Poly Pizza's gloves are realistic hands.

### 1.6 Junk, the yard and smashing

- [x] **Depends on:** 1.5.
- [x] **Files:** `features/junk/{junk_def.gd,junk.gd,yard.gd,smash.gd}`, `data/junk/{tin_can,bent_fork,kettle}.tres`, `data/metals/copper.tres`, `tests/selfplay/scenarios/smash.gd`, `tests/unit/test_smash.gd`.
- [x] **The change:**
  - `Yard.spawn`, `in_circle` and `clear`.
  - `Junk.hit(power)` takes hits away and breaks at 0. It sends `junk_hit`.
  - `Smash.resolve` hits everything within `MALLET_REACH` with `MALLET_POWER` and counts a combo.
  - Exploding junk chains.
  - When junk breaks, it calls a stub `ScrapField.burst` that only counts units, until 1.8.
- [x] **What you see:** junk dropped by a scenario breaks after its number of hits.
- [x] **Unit:** with a fixed seed, `resolve` at a point hits only junk within reach. An exploding item breaks its neighbours within its blast and no others.
- [x] **Live:** `--selfplay=smash --seed=1` spawns 6 junk items and aims the glove at each until it breaks. It passes when:
  - every item breaks;
  - the number of `junk_hit` events equals the sum of the items' `hits`;
  - the units sent to the burst stub equal the sum of `scrap_units`.
- [x] **Perf:** not applicable. The yard holds only dozens of items.
- **Done Dec 13, 2026.** Evidence:
  - Unit runner: `33 passed`. Six smash tests cover reach, breaking, blast radius, chains, combo and shiny scrap.
  - `smash --seed=1` passes with 18 `junk_hit` events and 60 scrap units. It also passes at speed 8.
  - If junk never breaks, `smash` fails all three of its checks.

  Notes:
  - The junk kinds are a tin bucket, an old cog and a bent pipe (copper). They replace the tin can, bent fork and kettle, because the Kenney packs have no fork or kettle model. The bent pipe still has the pack's grey-blue colour.
  - A blast breaks everything within 1.8 and chains breadth first.
  - The combo counts swings in a row that hit something.
  - The skeleton's scenery node is renamed `Scenery`, so `Yard` names the system.
  - The check for unbroken pieces first ran through a typed lambda. That errors on freed junk, so the check never really ran. It is a plain loop now.

### 1.7 Orders and the gate signpost (review)

- [x] **Depends on:** 1.6.
- [x] **Files:** `features/orders/{orders.gd,order_def.gd}`, `features/upgrades/signpost.gd` (the signpost actor, shared with milestone 4), `ui/signpost_panel.gd`, `data/orders/{rusted_heap,used_junk}.tres`, `tests/unit/test_orders.gd`, `tests/selfplay/scenarios/order.gd`.
- [x] **The change:**
  - A signpost by the yard gate. Clicking it opens the order list beside it.
  - `Orders.order(def)` spends the price, rolls the contents with `run.rng` and spawns them in a drop animation.
  - The rusted heap is free and recharges.
  - Orders refuse unless `flow.allows(ORDER)`.
- [x] **What you see:** click the gate signpost, pick the rusted heap, and junk drops into the yard.
- [x] **Unit:**
  - The same seed gives the same contents.
  - The rusted heap refuses while it recharges.
  - An order you can't afford changes nothing.
- [x] **Live:** `--selfplay=order --seed=3` clicks the signpost and picks the rusted heap through the UI. It passes when junk lands within 2 seconds, with a count inside the order's range. A second click before the recharge is refused.
- [x] **Perf:** not applicable.
- [x] **Review:** opening the panel beside the signpost reads clearly from the camera.
- **Done Dec 13, 2026, approved in review after the signpost was made more visible.** Evidence:
  - Unit runner: `38 passed`. Five order tests cover seeded contents, the heap's recharge, an unaffordable order, refusal outside Playing, and spending cash.
  - `order --seed=3` passes at speed 1 and speed 8. It clicks the signpost and the panel's button with real mouse events. The junk lands 0.63 s after the order (3 pieces, in range 3 to 5), and the second click during the recharge is refused.
  - Without the recharge check, `order` fails with 3 → 7 pieces. Without the glove's check for UI under the pointer, it fails because the panel clicks swing the mallet.

  Notes:
  - `RunState.orders` keeps one cooldown per order id in place of `heap_charge`. Any order with a recharge works the same way, and saves check the ids against the catalog.
  - The glove sends a click to the UI under the pointer first, then to a signpost hit by the camera ray, and only then swings.
  - The panel opens on the signpost's left, so it never covers the delivery pad on the right.
  - The signpost and the pad sit forward of the gate, so the camera sees them.
  - Self-play clicks move the mouse, press and release, each on its own drawn frame. At speed 8, a press and its release in one frame never reached the button.
  - **First review:** the signpost wasn't obvious enough as the place to order. It is now bigger, with a green "ORDERS" label above it. A glowing green arrow (Kenney's `arrow-rounded`) bobs above the label whenever something can be ordered. The signpost brightens and grows under the pointer. Its heights come from the model's measured size.
  - Self-play's window ignores the real mouse (`mouse_passthrough`), so moving your own mouse can't mix with a scenario's clicks.
  - Every self-play window now stays on top while it runs. `boot` fails, rather than passing, when no frames were drawn. That happens when the window is on another desktop.

### 1.8 Scrap field: bursts

- [x] **Depends on:** 1.6.
- [x] **Files:** `features/scrap/scrap_field.gd`, `data/metals/*.tres` (colours), `tests/unit/test_scrap_field.gd`, `tests/selfplay/scenarios/scrap_load.gd`.
- [x] **The change:**
  - `ScrapField` as packed arrays with one MultiMesh per metal (architecture 6.2 and 7.9).
  - `burst` scatters pieces that bounce and settle on the fixed tick.
  - Past the cap of 1,500 pieces, new units merge into nearby pieces.
  - `total_units` and `clear`.
- [x] **What you see:** broken junk bursts into coloured scrap that settles on the floor.
- [x] **Unit:**
  - `total_units` is conserved through `burst` and merging.
  - The piece count never passes the cap.
- [x] **Live:** `--selfplay=smash` from 1.6, now with the real field. It passes when `total_units` equals the sum of `scrap_units` after everything settles.
- [x] **Perf:**
  - **Metric:** the time of `ScrapField`'s tick.
  - **Probe:** the `scrap_load` scenario, which bursts until the cap is reached and runs 10 seconds.
  - **Baseline:** the frame time from 1.4.
  - **Fail:** the 95th-percentile tick over 1 ms, or the frame time's 95th percentile over the baseline plus 2 ms.
  - **Also record:** the same probe with 1,500 `Node3D` pieces, run once on a scratch branch, to confirm the decision in architecture 6.2. If nodes come within 20% of the arrays, write that into the decision log.
- **Done Dec 13, 2026.** Evidence:
  - Unit runner: `42 passed`. Four scrap tests check:
    - units conserved through bursts, settling and merging;
    - the cap holding;
    - a new metal at the cap keeping each metal's units apart;
    - pieces staying inside the yard.
  - `smash --seed=1` passes with 60 units and nothing still moving. It also passes at speed 8.
  - **Perf (`scrap_load`, M4 Mac):** cap reached at 7.0 s with at most 198 pieces moving. Scrap tick median 0.23 ms, p95 0.71 ms (limit 1 ms). Frame cost median 1.17 ms, p95 1.61 ms (limit 3.43 ms).
  - What got it under the limits:
    - Each MultiMesh has room for the whole cap, so adding a piece writes one slot.
    - The tick loops only over moving pieces.
    - Each piece's drawn size is cached.
    - A burst at the cap finds its merge target once, not once per piece. That took the frame p95 from 3.0 ms to 1.6 ms.
    - Shorter bounces cut the pieces in the air.
  - **Nodes comparison** (scratch scenario, not committed): 1,500 `MeshInstance3D` pieces had a faster tick (p95 0.42 ms against 0.71 ms), because moving a node runs in C++. But the frame cost p95 was 3.17 ms against 1.61 ms, and only 42 fps against about 120 fps, from 1,500 draw calls. Recorded in the decision log.

### 1.9 Juice (review)

- [x] **Depends on:** 1.6 and 1.8.
- [x] **Files:** `presentation/fx.gd`, `presentation/camera_rig.gd`, `autoload/{sfx,debug}.gd`, `features/junk/junk.gd` (squash and cracks).
- [ ] **The change** (not all done: cracks are deferred, see the notes):
  - Hit-stop, a white flash, squash and stretch, cracks and screen shake, all driven by `smashed`, `junk_hit` and `scrap_burst`.
  - Sound on every hit, from Prototype 1's list.
  - Each effect can be switched off in the F1 menu.
- [x] **What you see:** smashing feels like Prototype 1. Approved in review.
- [x] **Live:**
  - `--selfplay=smash --shots=/tmp/m1-juice` passes as before.
  - The same run with every effect switched off (`--juice=off`) gives the same `total_units`, which proves the juice changes no rule.
- [x] **Perf:** the frame time during the smash scenario stays under the baseline plus 3 ms at the 95th percentile.
- [x] **Review:** play for 2 minutes and compare with `prototypes/01-smash-sweep`.
- **Done Dec 13, 2026, approved in review after two reviewer-agent passes. Cracks are still deferred.** Evidence:
  - `smash --seed=1 --shots=/tmp/m1-juice` passes: 18 `junk_hit`, 60 units, frame cost p95 1.63 ms (limit 4.43 ms).
  - `tests/selfplay/same_result.sh 1` runs smash with juice on, with `--juice=off` and at `--speed=8`. All three end in the same scrap state (`814514821`), not only the same unit count. With Run's guard against 0 s ticks removed, the three states differ and the script fails.

  Notes:
  - Juice values are ported from Prototype 1:
    - hit-stop 0.05 s on a hit and 0.12 s on a break;
    - shake 0.3 and 0.55, as trauma squared;
    - squash spring 0.35 with stiffness 600 and damping 14;
    - flash 0.08 s.
  - Dust rings, puffs and sparks come from pools of 32 (`run/pool.gd`).
  - Sounds: hit, break, clunk on a burst, thud on a landing, whoosh on a swing.
  - `Debug` has a switch for each effect and for sound. `--juice=off` starts with all of them off.
  - **Not done: cracks.** They need a crack texture asset for decals on the 3D junk. The flash and squash show each hit for now.
  - **Reviewer agent's findings, fixed:**
    - Hit-stop changed where scrap came to rest. The 0 s ticks of time scale 0 still ran the rules, and how many ran depended on real time, so juice on and juice off ended differently. Now `Run` is the only game script with a physics tick. It skips 0 s ticks and ticks glove, orders, yard (junk) and scrap in a fixed order. Systems have `tick(delta)`. `test_rules` fails any other script that defines `_physics_process`. `Controls` latches a smash press so a click during a freeze isn't lost, and clears it when the glove isn't on.
    - `Fx` puts back the time scale if it is freed mid-freeze.
    - Second review: screen shake moved the aim, because aiming cast through the shaking camera. Aiming and clicks now use a still twin camera at the rest pose.
    - Files also changed by the fixes: `run/run.gd`, `autoload/controls.gd`, `features/glove/glove.gd`, `features/orders/orders.gd`, `features/junk/yard.gd`, `features/scrap/scrap_field.gd`, `run/pool.gd`, `tests/unit/test_rules.gd`, `tests/selfplay/same_result.sh`.
    - `Pool`'s comments promised a `reset()` and a report that didn't exist. Callers set nodes up on take, and smash's summary now reports each pool's most in use.
  - Found on the way:
    - At time scale 0, Godot still runs physics ticks of 0 s, so a stuck freeze looked like a running game. Self-play now skips 0 s ticks. Its watchdog fails a run whose game time stops for 5 s, where before the run hung.
    - The hit-stop could leave game time frozen when its timer fired a millisecond early. Only the latest freeze ends it now.
    - The music's stream leaked at quit. Self-play stops the music and waits two frames before quitting.

### 1.10 HUD and cheats

- [x] **Depends on:** 1.7.
- [x] **Files:** `ui/hud.gd`, `autoload/debug.gd` (cheats), `data/orders/used_junk.tres` (a cash price), `tests/selfplay/scenarios/economy.gd`.
- [x] **The change:**
  - The HUD shows coins and cash through `money_changed`.
  - Debug cheats add cash or coins through `run.wallet.add(..., &"cheat")`.
  - Used junk costs cash.
- [x] **What you see:** coins and cash in the top right.
- [x] **Live:** `--selfplay=economy` starts with 0 cash. It passes when:
  - ordering used junk is refused;
  - after a cheat adds 100 cash, the order succeeds;
  - the HUD's cash label equals `Money.format(wallet.cash)`;
  - income by source lists `cheat: 100`.
- [x] **Perf:** not applicable.
- **Built Dec 13, 2026.** Evidence:
  - `economy` passes: used junk is refused at 0 cash. The cheat adds 100 through the wallet, and the order then goes through. The HUD reads `$85`, matching the wallet. Income by source is `cheat: 100`.
  - `tests/selfplay/run_all.sh 1` prints `ALL PASS`. It runs boot, swing, smash, order, economy, scrap_load and the same-result check.

  Notes:
  - Used junk already cost $15 cash from step 1.7.
  - The HUD is `ui/hud.tscn`: coins in gold with a coin mark, cash in green. The number pops on a gain.
  - The cheats are F2 (+100 cash) and F3 (+100 coins), and buttons in the F1 menu. They go through `Debug.add_money`, which calls `run.wallet.add(..., &"cheat")`.
  - Self-play's runner sums `money_changed` gains by source and prints an `INCOME` line.

**Milestone 1 done when:** every step above passes, and `--selfplay=smash`, `order` and `economy` pass together in one run of `tests/selfplay/run_all.sh`.

**Milestone 1 done Dec 13, 2026.**
- `run_all.sh 1` prints `ALL PASS` with exit 0.
- A reviewer agent found the milestone complete: every check passed, and its mutations of the HUD, the cheat source and the cheat path each failed the economy scenario.
- Its follow-ups are fixed:
  - economy checks the HUD against `Money.format`, not the HUD's own formatter;
  - it checks the HUD's starting value, which caught a missing `hud.setup`;
  - `run_all.sh` needs `SELFPLAY PASS` and exit 0.
- Still open, and not blocking:
  - cracks (1.9);
  - the validator prints compile errors for scripts that need autoloads in `-s` mode;
  - economy burns the starting cash rather than starting from a built `RunState`.

---

## Milestone 2: the mint loop

### 2.1 The broom (review)

- [x] **Depends on:** 1.8.
- [x] **Files:** `features/glove/glove.gd` (the broom on the right button), `features/scrap/scrap_field.gd` (`push`), `tests/selfplay/scenarios/sweep.gd`.
- [x] **The change:** holding the right button shows the broom. Dragging it calls `ScrapField.push(from, to, BROOM_WIDTH)`, which moves pieces in the broom's path along with it.
- [x] **What you see:** big swipes move whole piles.
- [x] **Live:** `--selfplay=sweep --seed=2` bursts 200 units at point A and sweeps toward a box at B for 5 seconds. It passes when at least 90% of the units are inside B.
- [x] **Perf:**
  - **Metric:** the time of `push`.
  - **Probe:** `scrap_load` with a sweep over the full field.
  - **Fail:** the 95th percentile over 1 ms.
- [x] **Review:** sweeping feels generous early on, as the design scope asks.
- **Done Dec 13, 2026. Approved in review once the broom was made chunkier: a deeper and taller head, bigger bristles, a thicker handle, and `BROOM_WIDTH` 2.2 m. The open perf question took the default: the tick while sweeping a full field is accepted for now.** Evidence:
  - `sweep --seed=2` passes with 200 of 200 units inside B. It also passes at speed 8 and with seed 1.
  - Unit runner: `45 passed`. Two new push tests check that only the strip ahead of the head moves, units are conserved, and a still broom pushes nothing.
  - **Perf (`sweep_load`, a separate probe):** fills the field to its cap, then sweeps across all of it. Push p95 is 0.61 to 0.85 ms (limit 1 ms). Frame cost p95 is 2.4 to 3.1 ms (limit 3.43 ms).
  - Observed but not limited: the scrap tick while sweeping a full field reaches p95 1.2 to 1.7 ms, with up to 529 pieces sliding. If that ever matters, the next lever is merging pieces in the broom's pile.
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - The broom is a Blender model (`art_src/glove/build_broom.py`, `broom.blend` and `broom.glb`). A second glove instance grips its handle, and the mallet hides while it is out.
  - `BROOM_WIDTH` starts at 1.6 m, to be generous early.
  - `push` piles pieces just ahead of the head, funnels them toward its middle, and sets them sliding at the broom's speed (capped at 6 m/s). They drag to a stop on the floor (new floor-sliding state).
  - A bounding-box check turns away pieces outside the strip, which took push p95 from 1.5 to 0.6 ms.
  - The sweep scenario eases each stroke in and out like a hand. A stroke that stopped dead at full speed flung the pile 1.5 m past the box.
  - `scrap_load` was briefly given a sweep. That mixed 1.8's burst probe with this one, so it is back as it was and the sweep has its own probe.
  - **Reviewer agent's findings, fixed:**
    - The pile rode about 1 m ahead of the drawn broom. The broom was drawn trailing the aim while push used the raw aim, and pieces stayed where they entered the strip. Now the broom is drawn exactly at the push point, and push gathers every piece in the strip against the head (pile depth 0.4 m).
    - Push now uses the glove's smoothed direction (`swept(from, to, dir, width)`), as Prototype 3 did, so mouse jitter can't swing the bar sideways for a tick.
    - A sweep can't start over a UI panel.
    - New unit tests cover the pile hugging the head, the funnel narrowing the pile, and the pile sliding on after the broom stops. The funnel and carry mutants now fail them. A width mutant still passes, because the bounding-box cull also uses the width.
    - The `order` scenario now logs the panel state, hovered control, pointer and window size when nothing was ordered.
  - **Open for the user:** the scrap tick while sweeping a full 1,500-piece field is p95 1.0 to 1.2 ms. That is at or just over 1.8's 1 ms tick limit, which the plan's literal probe would apply. The reviewer flagged moving the sweep to its own probe as sidestepping that limit.
  - Seen in a screenshot, from before this step: scrap passes through Bubbles' bowl. The tank's collision comes with milestone 3.
  - `order` failed once inside `run_all` (a signpost click swung instead) and never again in 8 runs. It now records where any stray swing landed and where it aimed, so a repeat explains itself.

### 2.2 The conveyor

- [x] **Depends on:** 2.1.
- [x] **Files:** `features/scrap/conveyor.gd`, `locations/basement/basement.tscn` (the conveyor placed, with its mouth), `tests/unit/test_conveyor.gd`, `tests/selfplay/scenarios/conveyor.gd`.
- [x] **The change:**
  - Each tick, `take_in(mouth)` takes scrap from the field.
  - Lots move along the belt, and at the end `machine.accept()` is called.
  - When `accept` refuses, the belt stalls. When the belt is full, scrap stays on the floor.
- [x] **What you see:** scrap swept into the mouth rides the belt.
- [x] **Unit:** with a stub machine that refuses, the belt stalls, its lots stay put and `conveyor_stalled(true)` is sent once. With a stub that accepts, lots arrive in the order they entered.
- [x] **Live:** `--selfplay=conveyor` puts 50 units in the mouth. It passes when the stub machine receives 50 units within the belt's length divided by its speed, plus 1 second.
- [x] **Perf:** not applicable. The belt holds a fixed number of lots.
- **Built Dec 13, 2026.** Evidence:
  - Unit runner: `51 passed`. Three conveyor tests:
    - lots arrive in the order they entered;
    - a refusing machine stalls the belt, keeps the lot, and sends `conveyor_stalled` true then false once each;
    - a full belt leaves scrap on the floor with nothing lost.
  - `conveyor` passes at speed 1 and speed 8. 50 of 50 units reach the stand-in machine 2.52 s after they are placed (allowed 3.47 s).
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - `ScrapField.take_in(zone, max_lots)` returns one `ScrapLot` per metal and removes the rows. Compaction rebuilds the buffers in bulk.
  - `ScrapField.place()` lays one settled piece, for tests and scenarios.
  - The belt runs at 1.5 m/s with a 0.45 m gap between lots, 3.7 m long, so it holds 9 lots.
  - The mouth is marked on the floor with Kenney's `indicator-special-arrow`, pointing up the belt.
  - Until the machine exists, `Run` gives the belt a stand-in that refuses. A full belt stalls, and nothing is lost.
  - Scenarios that scatter scrap now count units on the belt as kept, and `sweep` bursts away from the mouth.
  - **Reviewer agent's findings, fixed:**
    - Every intake made floor pieces swap between nut and bolt. A piece's shape came from its row number, and taking rows out shifted them. The shape is now its own row array, set when the piece is made.
    - Eight rule breaks passed every test, and self-play passed a run with 8,400 script errors. Both runners now fail on any engine or script error through a `Logger`. A unit test that provokes one on purpose declares it in `allowed_errors`. New tests cover:
      - queue spacing on a stalled belt;
      - one free spot with two metals in the mouth;
      - `take_in` leaving every other piece unchanged (units, metal and shape) and leaving airborne pieces;
      - `max_lots`.
    - Lots waiting to move onto the belt were hidden. They now sit stacked at its start.
    - The skeleton's unused `ConveyorIn` and `ConveyorEnd` markers, named the opposite way round, are removed.
    - **Carried to 2.3:** one lot can hold a whole merged pile, so the machine must be able to take part of a lot. Otherwise a lot bigger than the hopper stalls the belt for good.

### 2.3 The mint machine

- [x] **Depends on:** 2.2.
- [x] **Files:** `features/machine/mint_machine.gd`, `data/stats.tres` (machine bases from the art pass's table), `tests/unit/test_mint_machine.gd`, `tests/selfplay/scenarios/mint.gd`.
- [x] **The change:** the hopper, batch, melt and stamp of architecture 7.11. Coins are credited with source `&"press"`. A tap on the machine starts a batch early.
- [x] **What you see:** the machine fills and, after the melt time, coins go up on the HUD. Its look comes in 2.4.
- [x] **Unit:**
  - A mixed batch of 30 tin and 10 copper pays `30 × tin + 10 × copper`, times `COIN_YIELD`.
  - A batch takes the cheapest metal first.
  - `accept` refuses past `HOPPER_CAPACITY`.
  - `start_early` with an empty hopper does nothing.
- [x] **Live:** `--selfplay=mint --seed=4` puts 60 tin units in the conveyor's mouth. It passes when `wallet.coins` rises by exactly the expected amount within the belt time plus `MELT_TIME` plus 1 second.
- [x] **Perf:** not applicable.
- **Built Dec 13, 2026.** Evidence:
  - Unit runner: `62 passed`. Seven machine tests cover:
    - a mixed batch paying `(30 × tin + 10 × copper) × COIN_YIELD`;
    - nothing paid before the melt is done;
    - cheapest metal first;
    - `accept` stopping at the capacity, including a partial take;
    - early start with an empty hopper doing nothing;
    - early start melting a part batch;
    - stamped coins counted as `press`.
  - `mint --seed=4` passes at speed 1 and speed 8. The first batch pays exactly 20 coins 9.52 s after the tin is placed (allowed 10.47 s). All 60 coins arrive at 23.57 s (allowed 25.47 s) in 3 batches, with nothing left on the belt or in the machine. Income: `press: 60`.
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - Stat bases come from the art pass's table: `MELT_TIME` 7 s, `BATCH_SIZE` 20, `HOPPER_CAPACITY` 40, `COIN_YIELD` 1.
  - **`accept(metal, units)` returns how many units it took** (the step 2.2 review's warning). The belt keeps the rest of a lot and stalls, so a lot bigger than the hopper empties over several batches. Architecture 7.10 and 7.11 are updated.
  - Signposts and the machine share a `clickables` group (`hit_by_ray`, `press`). A click on the machine starts a batch early.
  - The load scenarios count units anywhere in the pipeline as kept: floor, belt, hopper, batch and stamped (`Run.scrap_units_held()`).
  - **Reviewer agent: ready.** Its follow-ups are done:
    - The hopper holds at least one batch (`capacity() = max(HOPPER_CAPACITY, BATCH_SIZE)`), so a batch upgrade past the hopper can't stall the belt. That is reachable once upgrades exist.
    - New tests cover a tap that is used up after one early batch (the sticky-tap mutant now fails), and the belt keeping the rest of a lot the machine takes part of.
    - The mint summary prints "never" in place of a negative time.

### 2.4 The machine's look and the coin pile (review)

- [x] **Depends on:** 2.3 and 1.9.
- [x] **Files:** `features/machine/mint_machine.tscn`, `presentation/coin_pickup.gd`, `run/pool.gd`, `presentation/coin_pile.gd`, `tests/unit/test_pool.gd`.
- [x] **The change:**
  - The machine glows and shakes while melting, shows a gauge and dings when done.
  - Pooled coin pickups fly to the coin pile, in each metal's look.
  - The pile grows with `wallet.coins`.
  - Self-play reports the most pickups in use at once.
- [x] **What you see:** the press stamps a batch and coins fly onto a growing pile.
- [x] **Unit:** `Pool` reuses nodes and never makes more than its size.
- [x] **Live:** `--selfplay=mint --shots=/tmp/m2` passes as in 2.3. The most pickups in use is at most the pool's size.
- [x] **Perf:** the frame time while a batch of 500 units is stamped stays under the baseline plus 3 ms at the 95th percentile.
- [x] **Review:** the machine reads as working from the camera. The ding is satisfying.
- **Done Dec 13, 2026. Approved; the camera framing stays as it is for now.** Evidence:
  - Unit runner: `72 passed`. Three pool tests check that it reuses nodes, never makes more than its size, and reports a double give as an error that changes nothing.
  - `mint --seed=4 --shots=/tmp/m2` passes as in 2.3, with at most 20 of 200 pickups in use.
  - **Perf (`mint_load`):** a 500-unit batch stamped at once (900 coins) launches 60 pickups. Frame cost p95 is 2.20 ms (limit 4.43 ms).
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - `features/machine/mint_machine.tscn` holds the machine's Kenney models, moved out of the yard scenery: body, hopper, pipe and cog. It also holds a coin chute and a gauge on its front.
  - While melting, the machine takes an orange tint that pulses and deepens as the melt goes on, shakes, and turns its cog. The gauge reads `n/20` or `FULL n` when idle and `MELTING n%` while melting. A batch starts with a clunk and stamps with a ding.
  - The coin pile (`presentation/coin_pile.gd`) replaces the yard's static coin cylinders. It is six stacks of Kenney's coin, one coin per coin up to 40, then growing more slowly up to 180.
  - Pickups (`presentation/coin_pickup.gd`) are pooled (200), at most 60 a batch. They are split by metal, tinted by metal, and fly in an arc from the chute to the pile's top. Each lands with a collect sound.
  - Found on the way: Godot turns processing back on at ready when `_process` exists. Every idle pickup "landed" on its first frame and was given back to the pool twice, so no coins ever flew. Pickups now switch processing off in `_ready`, and `Pool.give` reports a double give as an error, which fails any test.
  - **Reviewer agent's findings, fixed:**
    - The pickups were drawn in the wrong place. They are children of the pile but were given world positions, so they flew off-screen behind the machine. They are `top_level` now and arc from the chute onto the pile.
    - The pile no longer pops to full at the stamp. The press's coins build it as their pickups land, while other changes (cheats) still show at once.
    - Per-metal shares used `roundi`, which could launch 61 pickups or skip a small metal. They use largest remainder now, so there are at most 60 and every metal gets at least one (`test_coin_pile`).
    - The pickup check could not fail. `mint` now fails if no pickup flew, if any never came back to the pool, or if the pile doesn't match the wallet. The reviewer's mutants (pickups never returned, a pile deaf to money) both fail it now.
  - **For the review:** the camera, approved in 1.4, cuts the machine off at the top left, and the glow reads faint at that distance. Say if the machine should move or the camera reframe.

### 2.5 The fence

- [x] **Depends on:** 2.3 and 1.10.
- [x] **Files:** `features/machine/fence.gd`, `locations/basement/basement.tscn` (the fence placed), `data/stats.tres` (`FENCE_RATE`), `tests/selfplay/scenarios/fence.gd`.
- [x] **The change:** clicking the fence turns all coins into `coins × FENCE_RATE` cash (architecture 7.12).
- [x] **What you see:** coins go to 0, and cash goes up.
- [x] **Live:** `--selfplay=fence` starts with 100 coins and clicks the fence. It passes when coins are 0 and cash is `100 × FENCE_RATE`, with source `&"fence"`.
- [x] **Perf:** not applicable.
- **Built Dec 13, 2026.** Evidence:
  - `fence` passes at speed 1 and speed 8. With 100 coins (a cheat), one real mouse click on the fence leaves 0 coins and cash +50, and income lists `fence: 50`.
  - `run_all.sh 1`: ALL PASS.

  Notes:
  - `FENCE_RATE` is 0.5 (a fence pays half face value). This is a tuning number for the pacing report in 2.6.
  - The counter is Kenney's survival-kit workbench, scaled to counter size, with a sign showing the rate. It joins the `clickables` group.
  - `cash_out` moves money only through the wallet: spend coins, add cash, both with source `fence`.
  - The step's first commit went in while `run_all` was failing, which is a slip. The next commit fixes it:
    - A real person's mouse leaked into self-play. In `order` the pointer read (64, −7) and (208, 158), positions the scenario never sent, even with `mouse_passthrough`. In a self-play run, the mouse bindings and the pointer now listen only to the scenario's device id (`Controls.SELFPLAY_DEVICE`), so a real mouse can't press or aim.
    - `swing`'s fourth aim point lay behind the new fence, which correctly took the click. The aim point moved to open floor.
    - That run's heavy frame costs (46 to 300 ms) came from load on the Mac and went away on the rerun.

### 2.6 The auto-player and the full loop (playtest)

- [x] **Depends on:** 2.5 and 1.7.
- [x] **Files:** `tests/selfplay/autoplayer.gd`, `tests/selfplay/scenarios/loop.gd`, `tests/selfplay/scenarios/pacing.gd`, `data/pacing_targets.tres`, `tests/selfplay/run_all.sh`.
- [x] **The change:**
  - The auto-player orders, smashes, sweeps into the mouth, cashes out at the fence and orders used junk with its earnings.
  - The `pacing` scenario prints the time of first coins, first cash and first paid order.
- [x] **What you see:** the game plays itself through whole loops.
- [x] **Live:** `--selfplay=loop --seed=5 --speed=4` runs 3 game minutes. It passes when:
  - at least one used-junk order is paid with cash that came from the fence;
  - no income comes from `cheat`;
  - the conveyor is never stalled for more than 10 seconds in a row.
- [x] **Perf:** frame time over the whole loop run. Fail if the 95th percentile is over the baseline plus 4 ms.
- [ ] **Playtest:** you play 10 minutes from a fresh start. Write down where it drags, as development plan step 3 describes.
- **Built Dec 13, 2026, waiting for the playtest.** Evidence:
  - `loop --seed=5 --speed=4` passes over 3 game minutes:
    - 6 used-junk orders, 5 of them paid with fence cash;
    - the longest conveyor stall was 5.1 s;
    - income `press: 618, fence: 309`, nothing from cheats;
    - frame cost p95 3.03 ms (limit 5.43 ms).
  - `pacing --seed=5 --speed=4`: first coins at 24.4 s (target 45 s), first cash at 33.8 s (target 60 s), first order paid with earned cash at 34.5 s (target 75 s).
  - `run_all.sh 1`: ALL PASS. It runs both milestones' 14 scenarios, with loop and pacing at speed 4, plus the same-result check.

  Notes:
  - The auto-player (`tests/selfplay/autoplayer.gd`) goes down a priority list each tick: smash the nearest landed junk, sweep loose scrap into the mouth, tap the machine for a part batch, cash out when there is nothing to smash or sweep, then order (used junk if affordable, else the rusted heap). It plays through real input only.
  - The pacing target is "first order paid with *earned* cash". The plan's "first paid order" happened at 0.4 s on the starting $20 and said nothing about the loop.
  - The targets live in `data/pacing_targets.tres` (`PacingTargets`). They are first guesses for the playtest to tune.
  - Game layout bugs the auto-player found:
    - The delivery pad sat behind the signpost from the camera, so every swing at fresh junk clicked the signpost instead. The pad moved to (6.6, 1.2), front right.
    - A click counted as a UI click whenever the mouse rested on UI, even with a scripted aim. `Controls.pointer_over_ui()` now applies only when the pointer is what aims. Self-play also marks real-mouse events handled, so they can't reach the HUD.
  - Loop runs repeat only roughly. Clicks are paced by drawn frames, which vary with machine load at speed 4. The rules stay deterministic (same_result). The loop reports scrap tick, push time and piece counts. Two seed-1 runs once showed a frame p95 of about 10 ms, and reruns showed 2.9 ms. That points to machine load, but it is worth watching.
  - **Milestone review by a reviewer agent.** 2.6 is ready for the playtest. Its findings, fixed:
    - `run_all` passed or failed by chance. All five load scenarios compared against step 1.4's 1.43 ms baseline, but the workshop now holds a machine, a belt and a pile, and `boot` measures about 1.96 ms. There is now one `SelfPlayScenario.BASELINE_P95_MS` (2.0 ms, measured over five boot runs) with a note to re-measure it when the scenery grows.
    - The frame-cost probe charged a skipped draw's gap to the next drawn frame, which explains the 10 ms and 70 ms outliers. A mark left from an earlier frame now starts over.
    - The delivery pad hung off the right edge of the screen. It moved to (5.4, 1.2).
    - The pacing targets couldn't catch a 2× slowdown. They are now 30, 40 and 45 s, and live beside their script in `tests/selfplay/pacing_targets.tres`, so an export without `tests/` carries neither.
    - The auto-player sat on coins while it swept. It now cashes out as soon as the coins pay for the next used-junk order.
    - A click on an order button ran `orders.order` from GUI input, outside the tick. Panel actions now go through `Run.queue` and run at the start of the next tick.
    - The auto-player reads the scrap field through `position_of` and `units_at`, not its private arrays. It logs an order only when the click lands.
  - `run_all.sh 1`: ALL PASS. Pacing, seed 1: 21.3 s, 24.3 s and 52.7 s. Seed 5: 21.4 s, 23.1 s and 33.4 s.

**Milestone 2 done when:** `tests/selfplay/run_all.sh` passes every scenario from both milestones, and the playtest notes are written into this file.

---

## What stays unproven after these milestones

- **Fun of the whole loop with danger.** Bots and the tank's hearts arrive in milestone 3. These milestones only prove the loop works and feels good to touch.
- **Phone performance.** Every perf number here is measured on the Mac. The first phone check is planned after milestone 3, as the rewrite plan says.
- **Pacing beyond the first minutes.** Without upgrades, the pacing report covers only the first coins and first cash. The targets for the first upgrade and the robot vacuum are tested in milestone 4.
