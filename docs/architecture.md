# Counterfeit Coin Workshop: Architecture

Dec 13, 2026 · @West

How the real game in `game/` is built. The [design scope](game-design-scope.md) says what the game is. The [rewrite plan](rewrite-plan.md) says what the prototypes taught us. This document says which pieces the game is made of, what each piece owns, and how the game moves from one moment to the next. The milestone 0 skeleton in `game/` is reference only: the real project is rewritten from this document.

**Status:** complete (Dec 13, 2026). The build steps for milestones 1 and 2 are in [plan-m1-m2.md](plan-m1-m2.md).

## 1. Three timescales

Everything in the game lives at one of three timescales. Knowing which one a thing belongs to tells you when it resets and whether it is saved.

| Timescale | Lasts | Holds | Saved |
|---|---|---|---|
| **Profile** | Forever | Tanks reached, decorations, settings, lifetime stats | Yes |
| **Run** | One tank, from arriving at a location until its boss is beaten | Cash, the coin pile, upgrade levels, tank hearts, the mint machine's hopper and batch, order timers, the goal's progress | Yes |
| **Moment** | Seconds to minutes | Junk, scrap, bots and coins flying around in the yard | No |

A run is what the design scope calls a prestige run. Run 1 is the fishbowl in Mom's basement. Beating its boss moves you to run 2, the aquarium in the harbor pet shop.

## 2. Glossary

One word per thing, in code and docs. Code names are in brackets.

**Places**

- **Location** (`LocationDef`): where a run happens: Mom's basement, the harbor pet shop and so on. Each has its own workshop scene, junk and boss.
- **Workshop** (`Workshop`): the whole place of a run. It holds the yard, the conveyor, the mint machine, the tank, the fence and the stations, all in one camera view.
- **Yard**: the floor where junk lands and where you smash. Bots walk here. Scrap lies here until it is swept.
- **Casino room** (`CasinoRoom`): a separate room. The camera moves there, and the workshop keeps running while you are away.
- **Room** (`Room`): which of the two the camera and pointer are in: the workshop or the casino room.

**The loop, in order**

- **Order** (`OrderDef`): something you buy with cash that brings a delivery. Kinds: rusted heap (free, recharges), used junk, working junk, premium crate and mystery dumpster.
- **Delivery**: what one order drops into the yard: junk items and sleeping bots.
- **Junk** (`JunkDef`, `Junk`): a thing in the yard that breaks after a number of hits. Its kind sets its look, its metal and how much scrap it gives.
- **Quirk**: a property one junk item can have: shiny (more scrap), exploding (breaks its neighbours) or magnetic (pulls nearby scrap into a clump).
- **Scrap** (`Scrap`): metal pieces on the floor. Each piece has a metal and a number of units. The broom and the robot vacuum push it. It is moved by our code, not by physics.
- **Metal** (`MetalDef`): tin, copper, nickel, silver, gold, platinum and space metal. The metal decides what a coin is worth and how it looks and sounds.
- **Conveyor** (`Conveyor`): the belt that carries scrap from the yard into the hopper.
- **Mint machine** (`MintMachine`): one machine that melts and stamps. Scrap goes into its **hopper**, which has a capacity. A **batch** is what is in the hopper when melting starts. When the batch is done, the press stamps it into coins by itself.
- **Coins**: fake money, one of the two currencies. They come out of the press as a stack of coin pickups and land on the **coin pile**. Coins in the pile are not banked: game over takes them.
- **Fence** (`Fence`): the stand-in counter that turns coins into cash at a fixed rate until the casino exists. It is removed when the first casino game ships.
- **Cash**: real money, the other currency. Buys orders, upgrades, repairs and the goal. Safe once banked.
- **Casino game** (`CasinoGameDef`): a coin-operated game in the casino room that turns coins into cash, with a hands-on part.

**Danger**

- **Bot** (`BotDef`, `Bot`): a junkbot. It arrives asleep in a delivery, wakes after a while and goes for the tank. Its kind sets its tier, its attack, its warning and its counter.
- **Tank** (`TankDef`, `Tank`): Bubbles' home, the one thing to protect. The word for every kind of home: the fishbowl is tank 1, the aquarium is tank 2. (The skeleton's `Bowl` becomes `Tank`.)
- **Hearts**: the tank's health, counted in half hearts. 3 hearts is 6.
- **Game over**: the tank reaching 0 hearts outside a boss fight.
- **Boss** (`BossDef`): the story boss of a location. It comes when the goal is bought.

**Progress**

- **Station** (`StationDef`): a thing with a signpost of upgrades next to it: the mint machine, the tool crate, the robot door and the tank.
- **Upgrade** (`UpgradeDef`): something bought at a station, in levels. Price is `cost × growth ^ level`. Each level changes one or more stats.
- **Stat** (`Stat`): a named number that upgrades change and systems read, such as melt time, hopper capacity or mallet reach. Phase 3 designs how this works.
- **Automation**: upgrades that do a job for you: the robot vacuum, the scrap chute, auto order and, in the casino, the grannies who feed the slots.
- **Goal**: the next tank, sold on the tank's signpost. Buying it brings the boss.
- **Move**: what happens after the boss is beaten. You move to the next location with the new tank, and a new run starts.
- **Decoration** (`DecorationDef`): a permanent bonus you can see in the tank. Kept in the profile across runs. Each beaten boss leaves one as a trophy, and more can be bought with cash.

## 3. Three kinds of thing in code

Every piece of the game is exactly one of these. Mixing them is what tangled the prototypes.

| Kind | What it is | Lives in | Changes at runtime | Saved |
|---|---|---|---|---|
| **Definition** | Numbers and content: a junk kind, an upgrade, a location | `data/*.tres` (Godot Resources) | Never | No: it ships with the game |
| **State** | Plain data about the current game: cash, levels, hearts, timers | `ProfileState`, `RunState` | Yes, only through the system that owns it | Yes |
| **Actor** | A node in the scene with behaviour and a look: a bot, a scrap piece, the glove | `actors/`, `world/` | Yes | No: moment timescale |

Rules that follow from this:

- A definition is never edited at runtime. An upgrade does not change `JunkDef.hits`. It changes a stat that the smash system reads.
- State is data with no nodes in it, so a test can build it, change it and check it without a scene.
- An actor can be thrown away at any time without losing progress. Anything that must survive goes into state first.

The core types, with their fields written in phase 3:

```
Definitions (data/)            State (saved)              Actors (scene)
  LocationDef                    ProfileState               Workshop, CasinoRoom
    TankDef, BossDef               tanks_reached            Junk, Scrap, CoinPickup
    orders: [OrderDef]             decorations              Bot, Boss
  OrderDef -> [JunkDef],[BotDef]   settings, stats          Tank (+ Bubbles)
  JunkDef -> MetalDef            RunState                   Glove, Broom
  BotDef                           location                 Conveyor, MintMachine
  MetalDef                         cash, coins              Fence, Signpost
  StationDef -> [UpgradeDef]       upgrade_levels
  UpgradeDef                       hearts
  DecorationDef                    machine (hopper, batch)
  CasinoGameDef                    orders (heap charge, timers)
                                   goal
```

## 4. Game flow

### The flow state machine

One node, `Flow`, owns which state the game is in. Nothing else changes it. Systems ask `Flow` what is allowed (can I order? does the pointer drive the glove or Bubbles?) instead of each keeping its own flag.

```mermaid
stateDiagram-v2
    [*] --> Title
    Title --> Arriving: new game or continue
    Arriving --> Playing: intro done
    Playing --> TankBroken: tank at 0 hearts
    TankBroken --> Playing: coin pile lost, yard cleared, tank repaired
    Playing --> BossIntro: goal bought, or rematch pressed
    BossIntro --> BossFight: siren ends (about 10 s)
    BossFight --> Playing: boss wins (hearts back to before the fight)
    BossFight --> BossWon: boss beaten
    BossWon --> Moving: loot collected
    Moving --> Arriving: next location loaded, new run
```

| State | What the player does | What runs | Lasts |
|---|---|---|---|
| **Title** | Picks new game or continue | Nothing in the workshop | Until a choice |
| **Arriving** | Watches Bubbles settle into the new tank and the workshop appear | Bubbles' lines, the camera move | A few seconds, skippable |
| **Playing** | Everything: order, smash, sweep, upgrade, go to the casino | Every workshop system | Most of the game |
| **TankBroken** | Watches Bubbles flop on the floor, furious | The coin pile scatters and is lost | About 3 seconds |
| **BossIntro** | Gets ready with the hand: repairs, last upgrades | A siren. Orders close. The boss eats every junk item and bot in the yard. The camera returns to the workshop | About 10 seconds |
| **BossFight** | Steers Bubbles' tank with WASD and dashes | The boss and its attacks, in time with the music. The mint machine keeps finishing its batch | Until one side wins |
| **BossWon** | Collects the loot | The loot burst | Until collected |
| **Moving** | Watches the move to the next location | Saving, loading the next location | A few seconds |

Rules the flow keeps:

- **Only Playing lets you order junk or go to the casino.** BossIntro closes orders, so no new danger arrives during the fight.
- **Game over only happens in Playing.** BossIntro clears the yard of bots, so nothing can hit the tank between buying the goal and the fight. In BossFight, losing all hearts means the boss wins, which is not game over.
- **Losing to the boss returns you to Playing** with the boss still waiting. The tank's signpost shows a **Rematch** button in place of the goal. You can earn more and buy upgrades (hearts carry into the fight) before trying again. This is the run's **goal progress**: not bought, boss waiting, or beaten.
- **Pausing is outside the flow.** The pause menu stops the whole tree in any state and changes nothing in it.

### The room, alongside the flow

In Playing, the camera is in one of two rooms. The room is separate from the flow state because the workshop keeps running either way.

```mermaid
stateDiagram-v2
    [*] --> InWorkshop
    InWorkshop --> InCasino: walk through the casino door
    InCasino --> InWorkshop: go back, or tap an alert
```

- The room changes where the camera looks and what the pointer can touch. It never pauses or slows the workshop.
- While you are in the casino room, alerts show at the screen edge ("a bot is going for the tank"). One tap takes you back.
- Any flow state other than Playing puts you back in the workshop. The siren of BossIntro pulls the camera back from the casino room.

### What controls what

| Flow state | Pointer drives | Keys drive |
|---|---|---|
| Playing, workshop | The glove: smash, broom, grab, signposts | Debug keys only |
| Playing, casino room | The casino games | Debug keys only |
| BossIntro | The glove | Debug keys only |
| BossFight | Nothing | WASD moves the tank, Space dashes |
| Every other state | Skip button | Skip key |

`Controls` stays the one place input arrives. `Flow` tells it which of these mappings is on.

## 5. What each transition keeps and resets

| Thing | Timescale | Game over | Boss wins | Boss beaten, move | Quit and load |
|---|---|---|---|---|---|
| Cash | Run | Kept | Kept | Reset to the new location's starting cash | Saved |
| Coin pile | Run | **Lost** | Kept | Reset to 0 | Saved |
| Upgrade levels, automation | Run | Kept | Kept | Reset | Saved |
| Tank hearts | Run | Repaired for free | Back to what they were before the fight | Full, in the new tank | Saved |
| Hopper and current batch | Run | Kept | Kept | Reset | Saved |
| Order cooldowns | Run | Kept | Kept | Reset | Saved |
| Goal progress | Run | Kept | Boss waiting | Not bought, for the next tank | Saved |
| Junk, scrap, bots, coin pickups in the yard | Moment | Cleared | Cleared at BossIntro | Cleared | Not saved |
| Tanks reached, decorations, lifetime stats | Profile | Kept | Kept | Kept, plus the boss's trophy and any decorations bought | Saved |
| Settings | Profile | Kept | Kept | Kept | Saved |

## 6. Foundations: three shapes that are hard to change

Three choices shape nearly every system, and changing them later means touching every file. For each one, two shapes were sketched and one was picked. The test for picking: each piece of state has one owner, each job has one way to be done, and callers need to know the least.

### 6.1 How upgrades change the game

Upgrades change numbers: melt time, hopper capacity, mallet reach, how many robot vacuums you have. Decorations change numbers too, and they last across runs.

**Shape A: each system computes its own numbers.** `MintMachine` reads `levels["melt"]` and works out `base_melt * 0.85 ^ level` in its own code. Every system has typed fields, and it is easy to see where a number comes from. But every new upgrade means new code in a system. Decorations need a second path into every system. And the rule "an upgrade level changes this number" ends up written in a dozen files.

**Shape B: named stats, computed in one place.** Each changeable number is a **stat** with an id in one enum, `Stat.Id`. Its starting value is in one table, `data/stats.tres`. An `UpgradeDef` lists its effects as data: which stat, add or multiply, and how much per level. Decorations list effects the same way. One function turns upgrade levels and decorations into the current value of every stat. Systems read `stats.value(Stat.Id.MELT_TIME)` and never look at upgrade levels.

**Picked: shape B.** An upgrade becomes a data file with no code. Decorations use the same path. Systems are simpler because they read one number. The usual weakness of named stats is typos in string names, so `Stat.Id` is an enum: the inspector shows a dropdown, and code that names a missing stat does not compile.

```gdscript
# data/types/stat.gd: every number an upgrade or decoration can change.
class_name Stat
enum Id { MELT_TIME, BATCH_SIZE, COIN_YIELD, HOPPER_CAPACITY,
          MALLET_POWER, MALLET_REACH, BROOM_WIDTH,
          VACUUM_COUNT, CHUTE, AUTO_ORDER, FENCE_RATE,
          TANK_HEARTS, SHIELD_COOLDOWN, SPIT_COOLDOWN }   # grows with the game

# data/types/stat_effect.gd
class_name StatEffect extends Resource
enum Op { ADD, MULTIPLY }
@export var stat: Stat.Id
@export var op := Op.ADD
@export var per_level := 0.0     # ADD: + per_level × level.  MULTIPLY: × per_level ^ level.

# data/types/upgrade_def.gd
class_name UpgradeDef extends Resource
@export var title: String
@export var station: StationDef
@export var price: Price          # currency + first price
@export var growth := 1.5         # price = first price × growth ^ level
@export var max_level := 1
@export var effects: Array[StatEffect]
```

Rules:

- **Stats are derived, never saved.** `Stats` is rebuilt from upgrade levels and decorations after every purchase and after loading. There is one formula: `(base + every ADD) × every MULTIPLY`.
- **An unlock is a stat that counts.** `VACUUM_COUNT` is 0 until the robot vacuum is bought. `AUTO_ORDER` is 0 or 1. A boolean is never a separate kind of upgrade.
- **Stats are global to the run.** Effects that depend on where something is, such as Bubbles' pep talk speeding up helpers near the tank, are logic in the system that has them, not stats.
- **Systems react to changes** through one signal, `stats.changed(id)`. The mint machine listens for `HOPPER_CAPACITY` to grow the hopper's look, for example.

### 6.2 From scrap to coins

The pipeline is: smash junk, scrap bursts out, the broom sweeps it onto the conveyor, the conveyor feeds the hopper, the machine melts a batch and stamps coins. There are two sub-questions. What is scrap, as data? What do metals do in a batch?

**Shape A: scrap is a node, metal is only a look.** Each scrap piece is a pooled `Node3D` carrying one value number. The hopper holds a total value, and coins = total × yield. It is the simplest version. But hundreds of nodes moved by the broom each frame are slow on a phone. And metal becomes paint, while the design says "what goes into the machine decides the coin".

**Shape B: scrap is rows in a field, metal is counted all the way.** All loose scrap lives in one `ScrapField`, as packed arrays (position, velocity, metal) drawn with one `MultiMeshInstance3D` per metal. The broom, the robot vacuum and magnets ask the field for the pieces in a circle and push them. The hopper and the batch count units per metal. Coins are worth `units × coin yield × metal's coin value`, summed over metals, and the press stamps coins in the look of each metal in the batch.

**Picked: shape B.** It is the rewrite plan's "scrap is moved by our own code" carried through. Pushing a thousand rows in a loop is cheap. A thousand nodes is not. Counting per metal costs one small dictionary, and it keeps the design's promise that metal matters. It also leaves room for metal-specific rules later, such as gold coins only for the VIP room, without changing the save.

```gdscript
# The stages, and who owns each:
#   ScrapField (actor data)  loose scrap on the floor: PackedVector3Array positions, ...
#   Conveyor   (actor data)  scrap riding the belt: an ordered list of (metal, progress)
#   MachineState (RunState)  hopper: Dictionary[StringName, int]   metal id -> units
#                            batch:  Dictionary[StringName, int]   what is melting now
#                            melt_left: float                      seconds
#   Wallet     (RunState)    coins: the face value of the coin pile, one number

# data/types/metal_def.gd
class_name MetalDef extends Resource
@export var id: StringName           # &"tin", &"copper", ...
@export var coin_value := 1.0        # coins per unit of scrap, before COIN_YIELD
@export var color: Color
@export var coin_mesh: Mesh
@export var stamp_sound: StringName
```

Rules:

- **Coins are one number.** The coin pile's worth is `wallet.coins`. Metals decide how much a batch adds and what the flying coins look like. The casino takes an amount of coins, not particular coins.
- **Coins are credited when the press stamps.** The coin pickups that fly to the pile are only for show, pooled and capped in number. Game over empties `wallet.coins` and scatters the pile's look.
- **Backlogs are visible, never lost.** When the hopper is full, the conveyor stops and scrap queues on it. When the conveyor is full, scrap stays on the floor.
- **A batch starts by itself** when the hopper holds `BATCH_SIZE` units, or early with a tap on the machine, as in Prototype 2.
- Hopper, batch and melt progress are saved (run timescale). Scrap in the field and on the belt is not (moment timescale).

### 6.3 Where state lives and how systems are wired

**Shape A: game state in autoloads.** `RunState`, `Stats`, `Economy` and `Flow` are autoloads, and systems reach them from anywhere. This is how the skeleton started. It is quick to write. But anything can change anything, tests must reset globals between cases, and the move to a new location means carefully resetting every autoload by hand.

**Shape B: a run owns its state and hands each system its part.** `Game`, the root scene, owns `ProfileState` and `Flow`. Each run is one node, `Run`, which owns `RunState`, `Stats` and the random number generator. It gives each system the part of the state that system owns, once, in a `setup()` call. Moving to a new location frees the old `Run` and builds a new one, so nothing has to be reset by hand.

**Picked: shape B.** Every piece of state has one owner you can name. A test builds a `RunState`, hands it to a system with no scene around it, and checks the result. The move to a new location becomes "free one node, build another". Autoloads stay only for services that hold no game state.

```
main.tscn
  Game                    owns ProfileState; starts and frees runs
    Flow                  the flow state machine (section 4) and what each state allows
    Run                   one per location; owns RunState, Stats, Rng
      Wallet  Orders  ScrapField  Conveyor  MintMachine  Fence
      Bots  Tank  Upgrades  Automation  Boss  CasinoRoom
      (the location's scenery)
    UI                    HUD, signpost panels, title, pause

Autoloads, holding no game state:
  Events    signals for observers: sound, shake, HUD, self-play
  Controls  input: pointer, aim, actions, which mapping is on
  Sfx, Music, SaveIO (reads and writes files only), Debug, SelfPlay
```

Who owns which part of `RunState`. Only the owner writes it. Others read it or call the owner.

| Part of `RunState` | Owner | Others who call the owner |
|---|---|---|
| `wallet` (coins, cash) | `Wallet` | Orders, Upgrades, Tank (repairs), Fence, casino games |
| `upgrade_levels` | `Upgrades` | Signpost panels |
| `tank` (hearts) | `Tank` | Bots and the boss (`hit`), Upgrades (repair) |
| `machine` (hopper, batch, melt) | `MintMachine` | Conveyor (`accept`) |
| `orders` (heap charge, timers) | `Orders` | Signpost panels, Automation (auto order) |
| `goal` (not bought, boss waiting, beaten) | `Run` | Flow |

Rules:

- **Calls down, signals up, events to observers.** A parent calls methods on its children. A child sends signals to its parent. The `Events` bus is only for observers: sound, screen shake, the HUD and self-play. **No game rule may depend on an `Events` listener.** If removing every listener breaks a rule, the rule is wired wrong.
- **Systems ask `Flow` what is allowed.** `Flow` keeps one table of what each state allows (`ORDER`, `GLOVE`, `STEER_TANK`, `ENTER_CASINO`). `Orders` asks `flow.allows(Flow.Action.ORDER)` and keeps no flag of its own.
- **The game runs on a fixed tick.** Game rules run at 60 ticks a second. `Run` is the only game script with a `_physics_process`. It skips the 0 s ticks that hit-stop causes and calls `tick(delta)` on each system in a fixed order (`test_rules` enforces this). Randomness comes from the run's seeded generator. The same seed and the same inputs give the same game, so self-play runs repeat exactly. Self-play can also run faster than real time for pacing reports.
- **The location scene holds the scenery and where things stand.** The shared system scenes (`MintMachine.tscn`, `Tank.tscn` and so on) are placed in each location scene in the editor. `Run` finds them by unique name and calls `setup()`.

## 7. The systems

One page per system, all in the same shape:

- **Owns:** the state only this system writes.
- **Reads:** definitions and stats it uses.
- **Interface:** what other code may call, and the signals it sends up to its parent.
- **Events:** what it sends on the `Events` bus, for observers only.

Systems are listed in the order a coin is made, then danger, then progress, then the frame around it.

### 7.1 Game

The root of `main.tscn`. Starts runs, frees them and saves.

- **Owns:** `ProfileState`. The current `Run` node.
- **Reads:** the list of locations in order (`data/locations.tres`).
- **Interface:** `start_run(location: LocationDef, state: RunState)`. `save()`. Listens to `Flow` to know when to start, end and save a run.
- **Events:** none.
- **Notes:** saves after every purchase, every 30 seconds in Playing, when quitting and in Moving. Section 8 has the save format.

### 7.2 Flow

The flow state machine of section 4.

- **Owns:** the current flow state.
- **Reads:** nothing.
- **Interface:** `state`. `allows(action: Flow.Action) -> bool`. `go(to: Flow.State)`, which refuses any move not in the diagram. Signal `state_changed(from, to)`.
- **Events:** `flow_changed(from, to)`.
- **Notes:** what each state allows is one table in this file: `{ PLAYING: [ORDER, GLOVE, ENTER_CASINO], BOSS_INTRO: [GLOVE], BOSS_FIGHT: [STEER_TANK], ... }`. A move the diagram lacks is a bug, so `go()` reports it with `push_error` and refuses. `Game` forwards `state_changed` to `Events.flow_changed`, so `Flow` itself never touches an autoload and runs in headless tests. Systems follow the same pattern: they send their own signal, and `Run` forwards it to `Events`.

### 7.3 Run

One location's playthrough. The root script of each location scene.

- **Owns:** `RunState`, `Stats`, the seeded generator `rng`, the goal's progress and the room (workshop or casino).
- **Reads:** its `LocationDef`.
- **Interface:** `setup(location, state, profile, flow)`. Typed properties for each system (`run.wallet`, `run.upgrades`, ...), used by the UI. `buy_goal()`. `rematch()`. `go_to_room(room)`. `clear_yard()`, which tells `Yard`, `ScrapField` and `Bots` to empty.
- **Events:** `room_changed(room)`. `goal_changed(progress)`.
- **Notes:** it calls `setup()` on every system in a fixed order, then rebuilds `Stats`. It is the only node that turns flow changes into calls on systems. TankBroken, for example, becomes `wallet.lose_coin_pile()`, `clear_yard()` and `tank.repair_free()`.

### 7.4 Wallet

All money. The skeleton's `Economy`, moved into the run.

- **Owns:** `RunState.wallet`: `coins` and `cash`.
- **Reads:** nothing.
- **Interface:** `can_afford(price: Price) -> bool`. `spend(price: Price) -> bool`. `add(currency, amount, source: StringName)`. `lose_coin_pile()`. Signal `changed(currency, amount, delta, source)`, which `Run` forwards to `Events.money_changed`.
- **Events:** `money_changed(currency, amount, delta, source)`.
- **Notes:** a `Price` is a currency and an amount, so a price in coins can never be paid in cash by mistake. `source` names who paid or earned (`&"press"`, `&"fence"`, `&"upgrade"`). Self-play and the pacing report count income by source.

### 7.5 Orders

Buying junk and dropping deliveries into the yard.

- **Owns:** `RunState.orders`: `cooldowns`, the seconds left before each order with a recharge (such as the rusted heap) can be bought again.
- **Reads:** `LocationDef.orders: Array[OrderDef]`. Stat `AUTO_ORDER`.
- **Interface:** `can_order(def) -> bool`. `order(def) -> bool`, which spends the price, rolls the contents and asks `Yard` and `Bots` to spawn them. Signal `delivered(def)`.
- **Events:** `order_placed(def)`, `delivery_landed(def, at)`.
- **Notes:** you order at a signpost by the yard gate. Clicking it opens the order list beside it, like an upgrade signpost. The contents are rolled with `run.rng` from the order's tables: junk kinds by weight, a count range, and bot kinds with a chance. A delivery spawns its actors at once, inside the drop animation, so there is no "paid but not delivered" state to save. Auto order is a timer here that calls `order()` with your chosen order when the yard holds fewer than N junk items.

```gdscript
class_name OrderDef extends Resource
@export var title: String
@export var price: Price                    # cash; the rusted heap's is 0
@export var recharge := 0.0                 # seconds; 0 = buy any time
@export var junk: Array[WeightedJunk]       # JunkDef + weight
@export var junk_count := Vector2i(4, 6)
@export var bots: Array[WeightedBot]
@export var bot_chance := 0.0               # per delivery
```

### 7.6 Yard

The junk on the floor.

- **Owns:** the junk actors (moment timescale).
- **Reads:** `JunkDef`.
- **Interface:** `spawn(def, at, quirk)`. `in_circle(at, radius) -> Array[Junk]`. `count()`. `clear()`.
- **Events:** none. Junk sends its own.
- **Notes:** a `Junk` actor knows its kind, its hits left and its quirk. Its `hit(power)` makes cracks, wobble and sound. When the hits run out it breaks, and asks `ScrapField.burst(at, metal, units)`.

```gdscript
class_name JunkDef extends Resource
@export var title: String
@export var model: PackedScene             # a Kenney model, sized once here
@export var size := 1.0
@export var hits := 3
@export var metal: MetalDef
@export var scrap_units := 10
@export var shiny_chance := 0.02           # quirks rolled per item
@export var exploding_chance := 0.0
@export var magnetic_chance := 0.0
```

### 7.7 Smash

Deciding what one swing of the mallet hit.

- **Owns:** the combo counter.
- **Reads:** stats `MALLET_POWER` and `MALLET_REACH`.
- **Interface:** `resolve(at: Vector3) -> int`, which returns how many things were hit. The glove calls it at the bottom of each swing, through `Run`.
- **Events:** `smashed(at, things_hit, combo)` for hit-stop, shake, flash and sound.
- **Notes:** it asks `Yard.in_circle` and `Bots.in_circle`, then calls `hit(power)` on each. Exploding junk calls `resolve` again at its own position, which makes the chain. Magnetic junk calls `ScrapField.pull` on nearby scrap every tick, so the scrap gathers into one clump that a single broom swipe clears. In the skeleton the glove only sent `Events.slammed`, so a game rule depended on an event. Now the swing is a call.

### 7.8 Glove

You. The pointer's actor in the workshop.

- **Owns:** its swing timing and which tool is out (mallet or broom).
- **Reads:** `Controls.aim()`. Stats `MALLET_REACH` and `BROOM_WIDTH`.
- **Interface:** signals `swung(at)` and `swept(from, to, dir, width)`, where `dir` is smoothed. `Run` turns them into `smash.resolve(at)` and `scrap_field.push(...)`.
- **Events:** none. Smash and the broom send their own.
- **Notes:** it does nothing unless `flow.allows(GLOVE)` and the room is the workshop. The left button smashes and holding the right button sweeps, as in Prototype 3.

### 7.9 ScrapField

All loose scrap, as data (section 6.2).

- **Owns:** packed arrays of position, velocity, metal and units, and the MultiMesh that draws them.
- **Reads:** `MetalDef` for colours.
- **Interface:** `burst(at, metal, units)`. `push(from, to, dir, width)` for the broom. `pull(at, radius, toward, strength)` for robot vacuums and magnets. `take_in(zone: Rect2) -> Array[ScrapLot]`, which removes and returns the pieces inside the conveyor's mouth. `total_units()`. `clear()`.
- **Events:** `scrap_burst(at, metal, units)`.
- **Notes:** there is one row per visible piece, capped (say 1,500). Past the cap, new scrap merges into nearby rows by adding units, so piece count stays fixed while the numbers grow. The rows move on the fixed tick.

### 7.10 Conveyor

The belt from the yard to the hopper.

- **Owns:** the lots riding the belt (moment timescale): metal, units and how far along each one is.
- **Reads:** its mouth (`Rect2`) and length from the scene.
- **Interface:** each tick, `scrap_field.take_in(mouth)`, move the lots along, and at the end `machine.accept(metal, units) -> int`, which returns how many units the hopper took. What it couldn't take stays on the front lot, and the belt stops until there is room.
- **Events:** `conveyor_stalled(stalled: bool)`.
- **Notes:** the belt holds a fixed number of lots. When it is full, `take_in` takes nothing and the scrap stays on the floor where you can see it.

### 7.11 MintMachine

Melts and stamps.

- **Owns:** `RunState.machine`: `hopper` and `batch` (metal id to units) and `melt_left`.
- **Reads:** `MetalDef`. Stats `HOPPER_CAPACITY`, `BATCH_SIZE`, `MELT_TIME` and `COIN_YIELD`.
- **Interface:** `accept(metal, units) -> int` (units taken, up to the hopper's room). `start_early()`, for a tap on the machine. `fill() -> float`, from 0 to 1, for the gauge. Signal `stamped(batch, coins)`.
- **Events:** `melt_started(batch)`. `coins_stamped(batch, coins, at)`, which the press animation and coin pickups use.
- **Notes:** each tick, if nothing is melting and the hopper holds `BATCH_SIZE` units (or `start_early` was called with anything in it), it moves up to `BATCH_SIZE` units from hopper to batch, cheapest metal first, and sets `melt_left = MELT_TIME`. When `melt_left` reaches 0, it calls `wallet.add(COINS, Σ units × coin_value × COIN_YIELD, &"press")`. It keeps running in every flow state, including the boss fight.

### 7.12 Fence

The stand-in counter that turns coins into cash.

- **Owns:** nothing saved.
- **Reads:** stat `FENCE_RATE`.
- **Interface:** `cash_out()`: all coins in, `coins × FENCE_RATE` cash out. A click on the fence calls it.
- **Events:** `fenced(coins, cash)`.
- **Notes:** the fence is removed completely when the first casino game ships, because pillar 4 says the casino is the only bridge. Self-play scenarios that use it switch to the slot machine then.

### 7.13 Bots

The junkbots.

- **Owns:** the bot actors (moment timescale).
- **Reads:** `BotDef`. The tank's position.
- **Interface:** `spawn(def, at)`, asleep. `in_circle(at, radius) -> Array[Bot]`. `awake_count()`. `clear()`. `stun_in_circle(at, radius, seconds)`, for Bubbles' water spit.
- **Events:** `bot_woke(bot)`, `bot_warning(bot, attack)`, `bot_attacked(bot, attack)`, `bot_broken(bot, at)`.
- **Notes:** each bot runs one state machine: asleep, waking, moving, winding up (the warning), attacking, recovering, stunned and broken. A bot kind is built from three parts, each a small `Resource` with code: how it **moves** (roll, hop, spring), how it **attacks** (tap, headbutt, throw a rock, drink the water) and how it **defends** (none, lid, armour plates, zap). New bots are new combinations, mostly with no new code. A part holds no state of its own. State lives on the `Bot` node, because one part resource is shared by every bot of that kind. Every attack's wind-up is at least 0.5 seconds, as the design scope requires. `AttackPart` asserts it when the definition loads, so a too-short warning cannot ship. A broken bot asks `ScrapField.burst` for 5 to 10 times a junk item's scrap if it was still asleep.

```gdscript
class_name BotDef extends Resource
@export var title: String
@export var tier: int                    # rusted 0 .. premium 3
@export var hits := 1
@export var wake_time := Vector2(8, 14)  # seconds asleep, rolled
@export var move: MovePart
@export var attack: AttackPart           # wind-up, damage in half hearts, counter
@export var defend: DefendPart
@export var metal: MetalDef
@export var scrap_units := 40
```

### 7.14 Tank

Bubbles' tank and Bubbles.

- **Owns:** `RunState.tank`: hearts in half hearts. Shield and spit cooldowns (moment timescale).
- **Reads:** its `TankDef`. Stats `TANK_HEARTS`, `SHIELD_COOLDOWN` and `SPIT_COOLDOWN`.
- **Interface:** `hit(half_hearts, from) -> bool`, which returns whether the tank broke. A ready bubble shield blocks the hit. `repair(half_hearts)`, paid through the tank's signpost. `repair_free()`. `target_point() -> Vector3`, where bots aim. In BossFight, `steer(direction)` and `dash()`. Signal `broken`.
- **Events:** `tank_hit(hearts, most)`, `tank_repaired(hearts, most)`, `tank_broken`, `shield_blocked`.
- **Notes:** `broken` goes up to `Run`. In Playing, `Run` tells `Flow` to go to TankBroken. In BossFight, it means the boss won. The tank does not know which, so one tank works in both. Bubbles' look, panic and lines are presentation that listens to these events.

### 7.15 Upgrades and stations

Buying upgrades at signposts.

- **Owns:** `RunState.upgrade_levels`: upgrade id to level.
- **Reads:** `StationDef` and `UpgradeDef`. `ProfileState.decorations`, for building stats.
- **Interface:** `price_of(def) -> Price`. `can_buy(def) -> bool`. `buy(def) -> bool`, which spends, raises the level and has `Run` rebuild `Stats`. Signal `bought(def, level)`.
- **Events:** `upgrade_bought(def, level)`.
- **Notes:** a `Signpost` actor in the scene holds one `StationDef`. Clicking it opens that station's panel in the UI beside it, with no shop screen. The tank's signpost also shows two things that are not upgrades: the goal (or Rematch), which calls `run.buy_goal()`, and decorations for sale before the move, which go into `ProfileState`.

### 7.16 Automation

Helpers that do jobs for you.

- **Owns:** helper actors: robot vacuums, the scrap chute and later the grannies in the casino room (moment timescale).
- **Reads:** stats `VACUUM_COUNT`, `CHUTE` and later `GRANNY_COUNT`.
- **Interface:** `sync()`, which makes the helpers in the scene match the stats. It runs after every stats rebuild and after loading.
- **Events:** none of its own. Helpers use the same calls as your hands, such as `ScrapField.pull` and `Fence.cash_out`.
- **Notes:** `sync()` adds or removes helpers until their number matches the stat. Running it twice changes nothing, so loading, buying and rebuilding all use the same call. Auto order lives in `Orders`. Tamed bots, if they stay in the design, would be one more kind of helper here.

### 7.17 Boss

The story boss fight, in the yard.

- **Owns:** the fight while it lasts: the boss actor, its phase and its health (moment timescale).
- **Reads:** `LocationDef.boss: BossDef`, with phases, attack patterns, music and tempo. The beat from `Music`.
- **Interface:** `Run` creates it in BossIntro and frees it after. Signals `won` and `lost`, the second from `tank.broken`.
- **Events:** `boss_phase(phase)`, `boss_attack_warned(pattern, beat)`, `boss_hurt(health, most)`.
- **Notes:** attacks are scheduled in beats, not seconds, from `Music.beat()`, so they stay in time with the song. Each pattern is data: which lamps fire, on which beats, and how many beats of warning. The tank's hearts are saved before the fight and put back if the boss wins.

### 7.18 Casino

The casino room and its games.

- **Owns:** which games stand in the room. Each game's own round state (moment timescale).
- **Reads:** `CasinoGameDef`: payout table, odds and unlock.
- **Interface:** every game extends `CasinoGame` and only ever calls `wallet.spend(Price(COINS, bet))` and `wallet.add(CASH, win, &"casino")`.
- **Events:** `casino_round(game, bet, win)`.
- **Notes:** the room is part of the run's scene, beside the workshop. The camera moves there, and the workshop keeps running (section 4). Games are self-contained scenes, so the coin pusher of Prototype 4 can be built and tested alone.

### 7.19 Presentation

Everything you see and hear that is not a rule.

- **Camera rig:** follows the room, zooms for big moments and shakes. Listens to `Events`.
- **Fx:** hit-stop, white flash, squash and stretch and particles. Listens to `smashed`, `scrap_burst`, `coins_stamped` and others. Each can be switched off in the debug menu.
- **Sfx and Music:** autoloads. `Music.beat()` gives the current beat for the boss.
- **Bubbles' lines:** lines by situation, in data, chosen when events fire.
- **HUD and edge alerts:** hearts, coins and cash. Alerts when a bot wakes while you are in the casino room.

Rule: nothing in presentation changes state. If every presentation node is removed, the game still plays the same in a self-play run, only without the look and sound.

## 8. Shared pieces

### 8.1 Events

Every event on the `Events` bus. Events are named in the past tense, and they report something that already happened. Listeners are observers: removing all of them changes no rule (section 6.3).

| Event | Carries | Sent by | Heard by |
|---|---|---|---|
| `flow_changed` | from, to | Flow | Music, HUD, Camera, SelfPlay |
| `room_changed` | room | Run | Camera, Music, HUD |
| `goal_changed` | progress | Run | Bubbles' lines, HUD |
| `money_changed` | currency, amount, delta, source | Wallet | HUD, SelfPlay |
| `order_placed` | order | Orders | Sfx |
| `delivery_landed` | order, at | Orders | Fx, Sfx, Camera |
| `junk_hit` | junk kind, at, broke | Junk | Fx, Sfx |
| `smashed` | at, things hit, combo | Smash | Fx (hit-stop, flash), Camera (shake), Sfx, SelfPlay |
| `scrap_burst` | at, metal, units | ScrapField | Fx, Sfx |
| `conveyor_stalled` | stalled | Conveyor | Machine look, Bubbles' lines |
| `melt_started` | batch | MintMachine | Machine look, Sfx |
| `coins_stamped` | batch, coins, at | MintMachine | Coin pickups, Sfx, SelfPlay |
| `fenced` | coins, cash | Fence | Fx, Sfx |
| `bot_woke` | bot | Bots | Edge alerts, Bubbles' lines, SelfPlay |
| `bot_warning` | bot, attack | Bots | Fx (red warning), Sfx |
| `bot_attacked` | bot, attack | Bots | Fx, Sfx |
| `bot_broken` | bot kind, at, was asleep | Bots | Fx, Sfx, SelfPlay |
| `tank_hit` | hearts, most | Tank | HUD, Camera, Bubbles' lines, SelfPlay |
| `tank_repaired` | hearts, most | Tank | HUD |
| `tank_broken` | | Tank | Fx, Music, SelfPlay |
| `shield_blocked` | | Tank | Fx, Sfx |
| `upgrade_bought` | upgrade, level | Upgrades | Fx, Bubbles' lines, SelfPlay |
| `boss_phase` | phase | Boss | Music, HUD |
| `boss_attack_warned` | pattern, beat | Boss | Fx |
| `boss_hurt` | health, most | Boss | HUD, Fx |
| `casino_round` | game, bet, win | Casino | Fx, Sfx, SelfPlay |

Rules:

- **Carry values, not nodes to keep.** A listener may read a node it is sent during the call, but never stores it. Bots and junk are freed at any time.
- **Presentation decides its own response.** No event asks for an effect. The skeleton's `shake_requested` goes away. `Camera` decides how hard to shake from `smashed` and `tank_hit`.
- A new event needs a line in this table.

### 8.2 Definitions and the catalog

Definitions are found by id, not by file path. File paths change when files move. Ids are written into saves and must not change.

- Every definition has `@export var id: StringName`, such as `&"melt_speed"` or `&"spring_bot"`.
- `Catalog` is an autoload holding no game state. At startup it loads every `.tres` under `data/` and keeps one map per type: `Catalog.upgrade(&"melt_speed") -> UpgradeDef`.
- Content lives in `data/`, and class scripts live with their system (section 8.8).

### 8.3 Validation

Some rules can't be expressed in GDScript's types, so a script checks them: `tools/validate_data.gd`, run headless with the unit tests and by `Catalog` in debug builds at startup. It fails when:

- two definitions of one type share an id;
- an upgrade's effect names a stat with no base value in `data/stats.tres`;
- an attack part's wind-up is under 0.5 seconds;
- a price is negative, a growth rate is below 1, or a weight table is empty;
- a location has no tank, no boss or no rusted heap order.

When a playtest finds a new rule like these, it goes into this script, not into a comment.

### 8.4 Saving

**Format.** One JSON file, `user://save.json`. JSON is readable, easy to diff in a bug report, and it can't carry code. Godot's own resource format can, which is why `.tres` is never used for saves.

```json
{
  "version": 1,
  "profile": {
    "tanks_reached": 2,
    "decorations": ["compactor_trophy", "castle"],
    "settings": { "music": 0.8, "sfx": 1.0 },
    "stats": { "coins_minted": 48210, "bots_broken": 312 }
  },
  "run": {
    "location": "harbor",
    "seed": 99128,
    "wallet": { "coins": 340.0, "cash": 1205.5 },
    "upgrade_levels": { "melt_speed": 3, "robot_vacuum": 1 },
    "tank": { "hearts": 5 },
    "machine": { "hopper": { "tin": 40, "copper": 12 }, "batch": {}, "melt_left": 0.0 },
    "orders": { "cooldowns": { "rusted_heap": 12.5 } },
    "goal": "not_bought"
  }
}
```

**Parsing at the boundary.** The save file is untrusted input. `ProfileState.from_dict()` and `RunState.from_dict()` read it into typed state. They clamp numbers to sane ranges and drop ids the catalog doesn't know, such as an upgrade removed in an update, with a warning. Past this function, code trusts the types.

**Versions.** `version` goes up whenever the shape changes. `SaveIO` keeps a list of steps, `migrate_1_to_2(data) -> data` and so on, and runs every step from the file's version up to the current one before parsing. Old saves always load. A test loads a saved file from each past version.

**Writing safely.** `SaveIO` writes to `save.json.tmp`, then renames it over `save.json`, keeping the previous file as `save.json.bak`. A crash during a save leaves the old save whole. Loading falls back to the backup if the main file fails to parse.

**When.** After every purchase, every 30 seconds in Playing, on quit and in Moving (section 7.1). Saving the same state twice writes the same file.

### 8.5 Money

**Picked: a 64-bit float, used only through three types.** A float reaches about 10^308. One run's prices grow like `cost × growth ^ level` over tens of levels. Runs reset at each move, so a run stays far below that limit. Floats keep 15 to 16 significant digits. That loses fractions of a coin once totals pass about a trillion, which no player can see.

- `Price`: a `Resource` with `currency` and `amount`, exported in definitions.
- `Wallet`: the only code that adds to or subtracts from money (section 7.4).
- `Money.format(amount) -> String`: `1,234` below ten thousand, then `12.3K`, `4.56M`, `7.89B`, `1.23T`, then letter pairs (`aa`, `ab`, ...) after that.

The endless post-ending tanks may break this limit. If the economy spreadsheet shows it, only these three types change, because no other code does money arithmetic.

### 8.6 Pooling

Pool only what is made and freed many times a second.

| Thing | How |
|---|---|
| Loose scrap | Rows in `ScrapField`, drawn by MultiMesh. No nodes (section 6.2) |
| Coin pickups flying to the pile | A `Pool` of 200 nodes. When it is empty, no new pickup appears: the coins are already credited |
| Debris and particle bursts | A `Pool` per effect, 32 each |
| Sound players | `Sfx` keeps its own pool (from the skeleton) |
| Junk, bots, helpers | Not pooled. They number in the dozens and live for seconds to minutes |

`Pool` is one small class: `take() -> Node` and `give(node)`. The caller sets a node up each time it takes one. A self-play run reports the most of each pool in use, so a pool that runs dry shows up in tests.

### 8.7 Debug menu and cheats

`Debug` stays an autoload holding no game state. It is on in debug builds only.

- **F1 menu:** frame rate, each juice effect on or off (from the skeleton), time scale (1, 2, 4 or 8 times), and pool and scrap counts.
- **Cheats:** add cash or coins, set any upgrade's level, spawn any order or bot kind, break the tank, skip to BossIntro, and teleport to any location.
- **Cheats use the same calls as the game.** `Debug` finds the `Run` through `Game` and calls `run.wallet.add(CASH, 1000, &"cheat")` or `run.upgrades.set_level(...)`. It never writes state directly. Money from cheats has its own source, so pacing reports leave it out.

### 8.8 Self-play and tests

Self-play drives the real game and decides pass or fail. Every milestone task's check is a self-play scenario or a unit test (phase 4).

- **Scenarios drive real input.** A scenario aims through `Controls.scripted_aim` and presses actions with `Input.action_press`, so the same path a player uses gets tested. A scenario never calls `smash.resolve` itself.
- **A scenario can choose its start.** Because state is plain data, a scenario can hand `Game` a built `RunState`: start with 500 cash and a robot vacuum, or with the boss waiting. No cheats are needed.
- **Repeatable.** `--seed=N` sets the run's generator. With the fixed tick (section 6.3), the same seed gives the same game.
- **Fast.** `--speed=N` runs N times as many ticks per real second, and each tick is still 1/60 s of game time. Raising `Engine.time_scale` alone would make each tick longer and break exact repeats, so the runner raises `physics_ticks_per_second` with it and fails any run that sees a tick of the wrong length. Measured in step 1.1: 16 game seconds took 16.5 s at speed 1 and 2.5 s at speed 8, startup included. `--headless` runs scenarios that take no screenshots.
- **The auto-player** (`tests/selfplay/autoplayer.gd`) plays like a simple person. It orders when the yard is empty, smashes the nearest junk, sweeps scrap toward the conveyor, cashes out and buys the cheapest upgrade it can afford. Scenarios reuse it.
- **The pacing report.** The `pacing` scenario runs the auto-player for a whole run. It prints the time of each first: first upgrade, robot vacuum, goal bought, boss beaten. It compares them against `data/pacing_targets.tres` (first upgrade within a minute, the robot vacuum at about 5 minutes). It fails when a time misses its target by more than the allowed margin.
- **Unit tests** run headless on logic with no scene: the stat formula, price growth, the wallet, the machine's batch arithmetic, Flow's allowed moves, order rolls with a seed, and save round trips and migrations.

### 8.9 Folder layout

This replaces the layout in the rewrite plan. **Code is grouped by feature**, so everything about bots is in one folder: the system, the actor, the definition classes and the parts. **Content stays in `data/`**, so all numbers can be browsed and tuned in one place.

```
game/
  main.tscn  game.gd  flow.gd
  autoload/        events, controls, catalog, save_io, sfx, music, debug
  run/             run.gd, run_state.gd, profile_state.gd, stats.gd, stat.gd,
                   stat_bases.gd, stat_effect.gd, wallet.gd, price.gd, money.gd, parse.gd, pool.gd
  features/
    orders/        orders.gd, order_def.gd
    junk/          yard.gd, junk.gd, junk_def.gd, smash.gd
    scrap/         scrap_field.gd, conveyor.gd, metal_def.gd
    machine/       mint_machine.gd, mint_machine.tscn, fence.gd
    bots/          bots.gd, bot.gd, bot_def.gd, parts/
    tank/          tank.gd, tank.tscn, bubbles.gd, tank_def.gd
    upgrades/      upgrades.gd, upgrade_def.gd, station_def.gd, signpost.gd, decoration_def.gd
    automation/    automation.gd, vacuum_bot.gd
    boss/          boss.gd, boss_def.gd, patterns/
    casino/        casino_room.tscn, casino_game.gd, casino_game_def.gd, games/
    glove/         glove.gd
  locations/       basement/basement.tscn, location_def.gd, ...
  presentation/    camera_rig.gd, fx.gd, lines.gd, coin_pickup.gd
  ui/              hud, signpost_panel, title, pause, alerts
  data/            stats.tres, locations.tres, pacing_targets.tres,
                   metals/ junk/ bots/ orders/ upgrades/ stations/ decorations/ locations/ casino/
  art/  audio/     as in the skeleton, with licences
  tests/           unit/, selfplay/ (runner, scenario, autoplayer, scenarios/)
  tools/           validate_data.gd
```

## Decision log

### Milestone 1 build (Dec 13, 2026)

- **Scrap stays as packed arrays and MultiMeshes (section 6.2), now measured.** With 1,500 pieces bursting 25 times a second:
  - Arrays: scrap tick p95 0.71 ms, frame cost p95 1.61 ms, about 120 fps.
  - One `MeshInstance3D` per piece: tick p95 0.42 ms, frame cost p95 3.17 ms, 42 fps.
  - Nodes move faster, because the work runs in C++. Drawing 1,500 separate nodes costs far more than that. If the tick ever matters, move its loop to C++ or a compute shader, not to nodes.

### Phase 2 (Dec 13, 2026)

- **The boss leaves a trophy.** Each beaten boss leaves one part, which goes into the profile as a decoration with a permanent bonus. The loot burst in BossWon is the payoff moment, and nothing else from it carries over.
- **The yard is not saved.** After loading, the yard starts empty. Quitting loses only what lay on the floor. Actors need no save code, and a save never breaks because an actor changed.
- **Decorations come from two places.** You get one free trophy per beaten boss, and you can buy more with cash at the tank's signpost before moving. Cash resets at the move, so the end of a run is when you spend it on decorations.

### Phase 3 (Dec 13, 2026)

- **Magnetic junk pulls scrap, not coins.** Coins are credited when the press stamps, so no coins lie on the floor. Magnetic junk drags nearby scrap into one clump instead.
- **The fence is removed** when the first casino game ships. The casino is then the only way to turn coins into cash.
- **Code is grouped by feature, content stays in `data/`.** This replaces the rewrite plan's layout, which grouped code by kind (`systems/`, `actors/`).
- **Money stays a 64-bit float**, used only through `Price`, `Wallet` and `Money.format`. Check again once the economy spreadsheet exists.
- **Saves are JSON with a version and migrations**, never `.tres`, written to a temporary file and renamed.

### Phase 4 (Dec 13, 2026)

- **Orders are bought at a signpost by the yard gate**, the same way upgrades are bought.
- **No hauling.** Coins are one number, and the casino room spends it directly. The coin cart and coin tube are cut. Casino automation is the grannies who feed the slots.
